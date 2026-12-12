"""Shared classroom scope for the catalog, admin panel, and attached files."""

from sqlalchemy import or_, select

from app.models import Classroom, Message, Project, User


def accessible_classes(user: User):
    query = select(Classroom)
    if user.super_admin:
        return query
    assigned = Classroom.id == user.classroom_id
    if user.professor:
        return query.where(or_(assigned, Classroom.created_by_id == user.id))
    return query.where(assigned)


def class_participants(class_ids):
    # Staff can teach or contribute to a class without changing their home class.
    return (
        select(Classroom.created_by_id.label("user_id"), Classroom.id.label("class_id")).where(
            Classroom.id.in_(class_ids), Classroom.created_by_id.is_not(None),
        )
        .union(
            select(Project.owner_id, Project.classroom_id).where(Project.classroom_id.in_(class_ids)),
            select(Message.sender_id, Message.classroom_id).where(Message.classroom_id.in_(class_ids)),
        )
        .subquery()
    )


def class_members(class_ids):
    participants = class_participants(class_ids)
    return or_(User.classroom_id.in_(class_ids), User.id.in_(select(participants.c.user_id)))
