"""Instructor roster and read-only submission review."""

from collections import defaultdict
from typing import Annotated

from fastapi import APIRouter, Depends, HTTPException, Request
from pydantic import BaseModel, StringConstraints
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError

from app.class_access import accessible_classes, class_members, class_participants
from app.models import Classroom, Project, User
from app.routers.assets import project_asset_ids
from app.routers.auth import CurrentSession, CurrentUser, DB, account
from app.routers.classroom import linked_assets, project_entry

router = APIRouter(prefix="/admin", tags=["admin"])


def _require_admin(user: CurrentUser) -> User:
    if not user.is_staff:
        raise HTTPException(403, "permission_denied")
    return user


AdminUser = Annotated[User, Depends(_require_admin)]


class NewClass(BaseModel):
    name: Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=100)]


@router.post("/classes", status_code=201)
def create_class(data: NewClass, db: DB, viewer: AdminUser):
    group = Classroom(name=data.name, created_by_id=viewer.id)
    db.add(group)
    try:
        db.flush()
        result = account(viewer, db, group)
        db.commit()
    except IntegrityError:
        db.rollback()
        if db.scalar(select(Classroom.id).where(Classroom.name == data.name)) is None:
            raise
        raise HTTPException(409, "class_name_taken") from None
    return result


@router.get("/overview")
def overview(db: DB, viewer: AdminUser):
    permitted = accessible_classes(viewer)
    class_ids = permitted.with_only_columns(Classroom.id)
    classes = {group.id: group.name for group in db.scalars(permitted.order_by(Classroom.name, Classroom.id))}
    memberships = defaultdict(set)
    for user_id, class_id in db.execute(select(class_participants(class_ids))):
        memberships[user_id].add(class_id)

    accounts = select(User).order_by(User.first_name, User.last_name, User.id)
    projects = select(
        Project.owner_id, Project.id, Project.classroom_id, Project.title, Project.hidden, Project.updated_at,
    ).where(Project.classroom_id.in_(class_ids)).order_by(
        Project.updated_at.desc(), Project.id.desc(),
    )
    if not viewer.super_admin:
        accounts = accounts.where(class_members(class_ids))

    uploads = defaultdict(list)
    for project in db.execute(projects):
        uploads[project.owner_id].append({
            "id": project.id,
            "classroom_id": project.classroom_id,
            "title": project.title,
            "hidden": project.hidden,
            "updated_at": project.updated_at,
        })
    members = [
        {
            "id": user.id,
            "classroom_id": user.classroom_id,
            "classroom_ids": sorted(memberships[user.id] | ({user.classroom_id} & classes.keys())),
            "name": f"{user.first_name} {user.last_name}",
            "username": user.username,
            "student_id": user.student_id,
            "active": user.active,
            "professor": user.professor,
            "super_admin": user.super_admin,
            "created_at": user.created_at,
            "created_via": user.created_via,
            "created_by": user.created_by,
            "uploads": uploads.get(user.id, []),
        }
        for user in db.scalars(accounts)
    ]
    return {"classes": [dict(id=id, name=name) for id, name in classes.items()], "accounts": members}


@router.get("/apps/{id}")
def submission(id: int, request: Request, db: DB, viewer: AdminUser, session: CurrentSession):
    class_ids = accessible_classes(viewer).with_only_columns(Classroom.id)
    project = db.scalar(select(Project).where(Project.id == id, Project.classroom_id.in_(class_ids)))
    if project is None:
        raise HTTPException(404, "build_unavailable")
    author = db.get(User, project.owner_id)
    assets = linked_assets(db, project_asset_ids(project), request, session)
    return {
        "classroom_id": project.classroom_id,
        "author": f"{author.first_name} {author.last_name}",
        "project": project_entry(project, assets),
    }
