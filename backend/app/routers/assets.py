"""Validate each file before it can be attached to a classroom record."""

import hmac
import time
from pathlib import Path, PurePosixPath
from typing import Annotated, Literal
from uuid import uuid4
from zipfile import is_zipfile

from fastapi import APIRouter, Form, HTTPException, Request, UploadFile
from fastapi.responses import FileResponse
from PIL import Image, ImageOps
from pydantic import StringConstraints
from sqlalchemy import delete, func, select, text, update
from sqlalchemy.orm import Session

from app.class_access import accessible_classes, class_members
from app.config import get_settings
from app.models import Asset, Classroom, LoginSession, Project, User
from app.routers.auth import ClassScope, DB

router = APIRouter(tags=["files"])
AssetId = Annotated[str, StringConstraints(pattern=r"^[a-f0-9]{32}$")]
Signature = Annotated[str, StringConstraints(pattern=r"^[a-f0-9]{64}$")]
Kind = Literal["avatar", "banner", "icon", "screenshot", "package", "video"]
_images = {"avatar": (2, 256), "banner": (4, 1200), "icon": (2, 256), "screenshot": (5, 1600)}
_image_formats = {"jpg": "JPEG", "jpeg": "JPEG", "png": "PNG", "webp": "WEBP"}
_packages = {"apk": "application/vnd.android.package-archive", "zip": "application/zip"}
_mib = 1024 * 1024
_stage_lifetime = 24 * 60 * 60
Image.MAX_IMAGE_PIXELS = 20_000_000


def _path(id: str) -> Path:
    return get_settings().uploads_dir / id


def _remove_files(ids):
    for id in ids:
        try:
            _path(id).unlink(missing_ok=True)
        except OSError:
            # A file may still be open by a download on Windows.
            continue


def _signature(asset_id: str, session: LoginSession) -> str:
    return hmac.digest(bytes.fromhex(session.digest), asset_id.encode("ascii"), "sha256").hex()


def asset_entry(asset: Asset, request: Request, session: LoginSession):
    # External players and Flutter's image loader only need this file-specific grant.
    url = request.url_for("download_asset", asset_id=asset.id).path
    return {
        "id": asset.id, "name": asset.name, "size": asset.size,
        "url": f"{url}?s={session.link_id}&sig={_signature(asset.id, session)}",
    }


def project_asset_ids(project: Project):
    return {id for id in (project.icon_id, project.package_id, project.video_id, *project.screenshot_ids) if id}


def claim_assets(db: Session, owner_id: int, previous: set[str], fields: dict[str, list[str | None]]):
    """Claim freshly uploaded files or retain attachments from this same record."""
    selected = set()
    for kind, ids in fields.items():
        for asset_id in ids:
            if asset_id is None:
                continue
            asset = db.get(Asset, asset_id)
            if (asset_id in selected or asset is None or asset.owner_id != owner_id
                    or asset.kind != kind or (asset.attached and asset_id not in previous)):
                raise HTTPException(422, "attachment_unavailable")
            asset.attached = True
            selected.add(asset_id)
    return previous - selected


def commit_assets(db: Session, removed: set[str]):
    if removed:
        db.execute(delete(Asset).where(Asset.id.in_(removed)))
    db.commit()
    _remove_files(removed)


def _store(file: UploadFile, kind: Kind, path: Path, extension: str) -> str:
    if kind in _images:
        limit, dimension = _images[kind]
        formats = _image_formats
    else:
        limit = 200 if kind == "package" else 100
        formats = _packages if kind == "package" else {"mp4": "video/mp4"}
    if extension not in formats or not file.size or file.size > limit * _mib:
        raise HTTPException(422, "invalid_attachment")

    if kind in _images:
        try:
            with Image.open(file.file, formats=[formats[extension]]) as original:
                if original.width * original.height > Image.MAX_IMAGE_PIXELS:
                    raise HTTPException(422, "invalid_attachment")
                image = ImageOps.exif_transpose(original).convert("RGBA")
                image.thumbnail((dimension, 400 if kind == "banner" else dimension))
                image.save(path, "WEBP", quality=85, exif=b"", icc_profile=b"")
        except (OSError, ValueError, Image.DecompressionBombError):
            raise HTTPException(422, "invalid_attachment") from None
        return "image/webp"

    if kind == "package" and not is_zipfile(file.file):
        raise HTTPException(422, "invalid_attachment")
    if kind == "video" and file.file.read(8)[4:8] != b"ftyp":
        raise HTTPException(422, "invalid_attachment")
    file.file.seek(0)
    with path.open("xb") as output:
        while chunk := file.file.read(_mib):
            output.write(chunk)
    return formats[extension]


@router.post("/uploads", status_code=201)
def stage_upload(file: UploadFile, kind: Annotated[Kind, Form()], scope: ClassScope, db: DB):
    if scope.group is None and kind not in {"avatar", "banner"}:
        raise HTTPException(409, "class_required")
    user = scope.user
    name = PurePosixPath((file.filename or "").replace("\\", "/")).name
    if not name or len(name) > 255 or any(ord(char) < 32 for char in name):
        raise HTTPException(422, "invalid_attachment")

    id = uuid4().hex
    path = _path(id)
    path.parent.mkdir(parents=True, exist_ok=True)
    now = int(time.time())
    try:
        content_type = _store(file, kind, path, Path(name).suffix[1:].lower())
        size = path.stat().st_size
        db.execute(text("BEGIN IMMEDIATE"))
        stale = list(db.scalars(delete(Asset).where(
            Asset.attached.is_(False), Asset.created_at < now - _stage_lifetime,
        ).returning(Asset.id)))
        count, used = db.execute(select(func.count(), func.coalesce(func.sum(Asset.size), 0)).where(
            Asset.owner_id == user.id, Asset.attached.is_(False),
        )).one()
        if count >= 30 or used + size > 640 * _mib:
            db.commit()
            _remove_files(stale)
            raise HTTPException(429, "attachment_quota")
        db.add(Asset(id=id, owner_id=user.id, kind=kind, name=name, size=size,
                     content_type=content_type, created_at=now))
        db.commit()
    except Exception:
        _remove_files({id})
        raise
    _remove_files(stale)
    return {"id": id}


def _can_download(db: Session, viewer: User, asset: Asset) -> bool:
    class_ids = accessible_classes(viewer).with_only_columns(Classroom.id)
    if asset.kind in {"avatar", "banner"}:
        return viewer.id == asset.owner_id or viewer.super_admin or db.scalar(select(User.id).where(
            User.id == asset.owner_id, class_members(class_ids),
        )) is not None

    # The app's class determines who can download a build, even if the author teaches elsewhere.
    projects = select(Project).where(Project.owner_id == asset.owner_id, Project.classroom_id.in_(class_ids))
    if not viewer.is_staff and viewer.id != asset.owner_id:
        projects = projects.where(Project.hidden.is_(False))
    return any(asset.id in project_asset_ids(project) for project in db.scalars(projects))


@router.get("/files/{asset_id}", name="download_asset")
def download_asset(asset_id: AssetId, db: DB, s: AssetId | None = None, sig: Signature | None = None):
    unavailable = HTTPException(404, "attachment_unavailable")
    session = db.scalar(select(LoginSession).where(LoginSession.link_id == s)) if s and sig else None
    if session is None or session.expires_at <= int(time.time()):
        raise unavailable
    if not hmac.compare_digest(_signature(asset_id, session), sig):
        raise unavailable

    asset = db.get(Asset, asset_id)
    path = _path(asset_id)
    if asset is None or not asset.attached or not path.is_file():
        raise unavailable
    viewer = db.get(User, session.user_id)
    if viewer is None or not viewer.active or not _can_download(db, viewer, asset):
        raise unavailable
    return FileResponse(
        path, media_type=asset.content_type,
        filename=asset.name if asset.kind in {"package", "video"} else None,
        content_disposition_type="inline" if asset.kind == "video" else "attachment",
        headers={"X-Content-Type-Options": "nosniff", "Referrer-Policy": "no-referrer", "Cache-Control": "no-store"},
    )
