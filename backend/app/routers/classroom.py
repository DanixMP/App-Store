"""Class-scoped catalog, profiles, milestones, and chat."""

import time
from datetime import datetime, timedelta, timezone
from typing import Annotated
from urllib.parse import urlsplit
from uuid import UUID

from fastapi import APIRouter, HTTPException, Request
from pydantic import BaseModel, Field, StringConstraints, field_validator, model_validator
from sqlalchemy import func, or_, select, text

from app.class_access import class_members
from app.models import Asset, Contribution, Message, Project, User
from app.routers.assets import AssetId, asset_entry, claim_assets, commit_assets, project_asset_ids
from app.routers.auth import ClassScope, CurrentSession, DB

router = APIRouter(tags=["classroom"])
_tehran = timezone(timedelta(hours=3, minutes=30))


class ProjectData(BaseModel):
    title: Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=100)]
    description: Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=1600)]
    screenshots: list[AssetId] = Field(min_length=1, max_length=5)
    icon: AssetId | None = None
    package: AssetId | None = None
    video: AssetId | None = None
    video_link: str | None = Field(default=None, max_length=2048)
    repository: str | None = Field(default=None, max_length=2048)

    @field_validator("video_link", "repository")
    @classmethod
    def validate_link(cls, value):
        if value is not None:
            link = urlsplit(value)
            if (link.scheme not in {"https", "http"} or not link.hostname or link.username is not None
                    or any(char.isspace() or ord(char) < 32 for char in value) or "\\" in value):
                raise ValueError("Expected an HTTP(S) URL")
        return value

    @model_validator(mode="after")
    def one_video(self):
        if self.video and self.video_link:
            raise ValueError("Choose a video file or link")
        return self


class NewProject(ProjectData):
    publication_key: UUID


class Visibility(BaseModel):
    hidden: bool


class ProfileData(BaseModel):
    bio: Annotated[str, StringConstraints(strip_whitespace=True, max_length=400)]
    avatar: AssetId | None = None
    banner: AssetId | None = None


class Rules(BaseModel):
    required_apps: int = Field(ge=1, le=1000)
    target_students: int | None = Field(default=None, ge=1)


class ChatData(BaseModel):
    body: Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=500)]


def linked_assets(db: DB, ids: set[str], request: Request, session: CurrentSession):
    assets = {}
    # Stay below SQLite's variable limit even in classes with many submissions.
    asset_ids = list(ids)
    for index in range(0, len(asset_ids), 500):
        for asset in db.scalars(select(Asset).where(Asset.id.in_(asset_ids[index:index + 500]))):
            assets[asset.id] = asset_entry(asset, request, session)
    return assets


def project_entry(project: Project, assets: dict):
    return dict(id=project.id, owner_id=project.owner_id, title=project.title,
                description=project.description, hidden=project.hidden,
                updated_at=project.updated_at, icon=assets.get(project.icon_id),
                screenshots=[assets[id] for id in project.screenshot_ids if id in assets],
                package=assets.get(project.package_id), video=assets.get(project.video_id),
                video_link=project.video_link, repository=project.repository)


def _messages(db: DB, class_id: int):
    messages = db.scalars(select(Message).where(Message.classroom_id == class_id)
                          .order_by(Message.id.desc()).limit(200)).all()
    return [dict(id=item.id, sender_id=item.sender_id, body=item.body, sent_at=item.sent_at)
            for item in reversed(messages)]


@router.get("/classroom")
def classroom(request: Request, db: DB, scope: ClassScope, session: CurrentSession):
    user, group = scope.user, scope.group
    members = [user]
    projects = []
    messages = []
    contributions = []
    rules = dict(required_apps=1, target_students=None)
    if group is not None:
        members = db.scalars(select(User).where(or_(User.id == user.id, class_members([group.id])))
                             .order_by(User.first_name, User.id)).all()
        query = select(Project).where(Project.classroom_id == group.id)
        if not user.is_staff:
            query = query.where(or_(Project.hidden.is_(False), Project.owner_id == user.id))
        projects = db.scalars(query.order_by(Project.updated_at.desc(), Project.id.desc())).all()
        messages = _messages(db, group.id)
        start = (datetime.now(_tehran).date() - timedelta(days=371)).isoformat()
        contributions = db.scalars(select(Contribution).where(
            Contribution.classroom_id == group.id, Contribution.day >= start,
        ))
        rules = dict(required_apps=group.required_apps, target_students=group.target_students)

    ids = {id for member in members for id in (member.avatar_id, member.banner_id) if id}
    for project in projects:
        ids.update(project_asset_ids(project))
    assets = linked_assets(db, ids, request, session)

    return {
        "members": [dict(id=member.id, name=f"{member.first_name} {member.last_name}",
                         username=member.username, bio=member.bio, professor=member.professor,
                         super_admin=member.super_admin,
                         avatar=assets.get(member.avatar_id), banner=assets.get(member.banner_id))
                    for member in members],
        "projects": [project_entry(project, assets) for project in projects],
        "messages": messages,
        "contributions": [dict(member_id=item.member_id, day=item.day) for item in contributions],
        "rules": rules,
    }


def _project(db: DB, class_id: int, id: int):
    project = db.get(Project, id)
    if project is None or project.classroom_id != class_id:
        raise HTTPException(404, "build_unavailable")
    return project


def _save_project(db: DB, user: User, project: Project, data: ProjectData, previous: set[str]):
    removed = claim_assets(db, user.id, previous, {
        "icon": [data.icon], "screenshot": data.screenshots, "package": [data.package], "video": [data.video],
    })
    project.title = data.title
    project.description = data.description
    project.icon_id = data.icon
    project.screenshot_ids = data.screenshots
    project.package_id = data.package
    project.video_id = data.video
    project.video_link = data.video_link
    project.repository = data.repository
    project.updated_at = int(time.time())
    db.add(project)
    db.add(Contribution(classroom_id=project.classroom_id, member_id=user.id,
                        day=datetime.now(_tehran).date().isoformat()))
    db.flush()
    result = {"id": project.id}
    commit_assets(db, removed)
    return result


@router.post("/apps", status_code=201)
def publish(data: NewProject, db: DB, scope: ClassScope, session: CurrentSession, request: Request):
    class_id = scope.class_id
    user = scope.user
    db.execute(text("BEGIN IMMEDIATE"))
    key = str(data.publication_key)
    project = db.scalar(select(Project).where(Project.owner_id == user.id, Project.publication_key == key))
    if project is None:
        project = Project(classroom_id=class_id, owner_id=user.id, publication_key=key)
        project_id = _save_project(db, user, project, data, set())["id"]
    elif project.classroom_id != class_id:
        raise HTTPException(409, "invalid_fields")
    else:
        project_id = project.id
    return {"id": project_id, "classroom": classroom(request, db, scope, session)}


@router.patch("/apps/{id}")
def edit(id: int, data: ProjectData, db: DB, scope: ClassScope, session: CurrentSession, request: Request):
    db.execute(text("BEGIN IMMEDIATE"))
    project = _project(db, scope.class_id, id)
    if scope.user.id != project.owner_id:
        raise HTTPException(403, "permission_denied")
    _save_project(db, scope.user, project, data, project_asset_ids(project))
    return {"id": id, "classroom": classroom(request, db, scope, session)}


@router.delete("/apps/{id}")
def delete_project(id: int, db: DB, scope: ClassScope, session: CurrentSession, request: Request):
    db.execute(text("BEGIN IMMEDIATE"))
    project = _project(db, scope.class_id, id)
    if scope.user.id != project.owner_id and not scope.user.is_staff:
        raise HTTPException(403, "permission_denied")
    assets = project_asset_ids(project)
    db.delete(project)
    commit_assets(db, assets)
    return classroom(request, db, scope, session)


@router.patch("/apps/{id}/hide")
def set_visibility(id: int, data: Visibility, db: DB, scope: ClassScope, session: CurrentSession, request: Request):
    if not scope.user.is_staff:
        raise HTTPException(403, "permission_denied")
    project = _project(db, scope.class_id, id)
    project.hidden = data.hidden
    db.commit()
    return classroom(request, db, scope, session)


@router.patch("/me")
def update_profile(data: ProfileData, db: DB, scope: ClassScope, session: CurrentSession, request: Request):
    user = scope.user
    db.execute(text("BEGIN IMMEDIATE"))
    db.refresh(user)
    previous = {id for id in (user.avatar_id, user.banner_id) if id}
    removed = claim_assets(db, user.id, previous, {"avatar": [data.avatar], "banner": [data.banner]})
    user.bio = data.bio
    user.avatar_id = data.avatar
    user.banner_id = data.banner
    commit_assets(db, removed)
    return classroom(request, db, scope, session)


@router.patch("/classes/{id}/settings")
def update_rules(id: int, data: Rules, db: DB, scope: ClassScope, session: CurrentSession, request: Request):
    group = scope.group
    if not scope.user.is_staff or group is None or group.id != id:
        raise HTTPException(403, "permission_denied")
    db.execute(text("BEGIN IMMEDIATE"))
    count = db.scalar(select(func.count(User.id)).where(User.classroom_id == id, User.professor.is_(False)))
    if data.target_students is not None and data.target_students > count:
        raise HTTPException(422, "student_target_invalid")
    group.required_apps = data.required_apps
    group.target_students = data.target_students
    db.commit()
    return classroom(request, db, scope, session)


@router.get("/chat/messages")
def chat(db: DB, scope: ClassScope):
    return _messages(db, scope.class_id)


@router.post("/chat/messages", status_code=201)
def send(data: ChatData, db: DB, scope: ClassScope):
    class_id = scope.class_id
    db.add(Message(classroom_id=class_id, sender_id=scope.user.id, body=data.body, sent_at=int(time.time())))
    db.commit()
    return _messages(db, class_id)


@router.delete("/chat/messages/{id}")
def delete_message(id: int, db: DB, scope: ClassScope):
    class_id = scope.class_id
    message = db.get(Message, id)
    if message is None or message.classroom_id != class_id:
        raise HTTPException(404, "message_unavailable")
    if message.sender_id != scope.user.id and not scope.user.is_staff:
        raise HTTPException(403, "permission_denied")
    db.delete(message)
    db.commit()
    return _messages(db, class_id)
