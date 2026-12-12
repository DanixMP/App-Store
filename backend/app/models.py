"""Persisted classes, accounts, and classroom activity."""

from sqlalchemy import (
    BigInteger, Boolean, CheckConstraint, ForeignKey, Index, JSON, String, Text,
    UniqueConstraint, false,
)
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column


class Base(DeclarativeBase):
    pass


class Classroom(Base):
    __tablename__ = "classes"

    id: Mapped[int] = mapped_column(primary_key=True)
    name: Mapped[str] = mapped_column(String(100), unique=True)
    created_by_id: Mapped[int | None] = mapped_column(ForeignKey("users.id"), index=True)
    required_apps: Mapped[int] = mapped_column(default=1)
    target_students: Mapped[int | None]


class User(Base):
    __tablename__ = "users"
    __table_args__ = (
        CheckConstraint(
            "super_admin = (classroom_id IS NULL) AND NOT (super_admin AND professor)",
            name="ck_users_admin_class",
        ),
    )

    id: Mapped[int] = mapped_column(primary_key=True)
    classroom_id: Mapped[int | None] = mapped_column(ForeignKey("classes.id"), index=True)
    username: Mapped[str] = mapped_column(String(20), unique=True)
    password_hash: Mapped[str] = mapped_column(String(255))
    first_name: Mapped[str] = mapped_column(String(60))
    last_name: Mapped[str] = mapped_column(String(60))
    student_id: Mapped[str | None] = mapped_column(String(24), unique=True)
    recovery_email: Mapped[str | None] = mapped_column(String(254))
    recovery_phone: Mapped[str | None] = mapped_column(String(16))
    professor: Mapped[bool] = mapped_column(Boolean, default=False)
    super_admin: Mapped[bool] = mapped_column(Boolean, default=False, server_default=false())
    active: Mapped[bool] = mapped_column(Boolean, default=True)
    created_at: Mapped[int | None] = mapped_column(BigInteger)
    created_via: Mapped[str | None] = mapped_column(String(8))
    created_by: Mapped[str | None] = mapped_column(String(255))
    bio: Mapped[str] = mapped_column(Text, default="")
    avatar_id: Mapped[str | None] = mapped_column(String(32))
    banner_id: Mapped[str | None] = mapped_column(String(32))

    @property
    def is_staff(self) -> bool:
        return self.professor or self.super_admin


class LoginSession(Base):
    __tablename__ = "sessions"

    digest: Mapped[str] = mapped_column(String(64), primary_key=True)
    link_id: Mapped[str] = mapped_column(String(32), unique=True)
    user_id: Mapped[int] = mapped_column(ForeignKey("users.id"), index=True)
    expires_at: Mapped[int] = mapped_column(BigInteger, index=True)


class Asset(Base):
    __tablename__ = "assets"

    id: Mapped[str] = mapped_column(String(32), primary_key=True)
    owner_id: Mapped[int] = mapped_column(ForeignKey("users.id"), index=True)
    kind: Mapped[str] = mapped_column(String(10))
    name: Mapped[str] = mapped_column(String(255))
    size: Mapped[int]
    content_type: Mapped[str] = mapped_column(String(60))
    created_at: Mapped[int] = mapped_column(BigInteger)
    attached: Mapped[bool] = mapped_column(default=False)


class Project(Base):
    __tablename__ = "apps"
    __table_args__ = (
        UniqueConstraint("owner_id", "publication_key", name="uq_apps_publication"),
        {"sqlite_autoincrement": True},
    )

    id: Mapped[int] = mapped_column(primary_key=True)
    classroom_id: Mapped[int] = mapped_column(ForeignKey("classes.id"), index=True)
    owner_id: Mapped[int] = mapped_column(ForeignKey("users.id"), index=True)
    publication_key: Mapped[str] = mapped_column(String(36))
    title: Mapped[str] = mapped_column(String(100))
    description: Mapped[str] = mapped_column(Text)
    icon_id: Mapped[str | None] = mapped_column(String(32))
    screenshot_ids: Mapped[list[str]] = mapped_column(JSON)
    package_id: Mapped[str | None] = mapped_column(String(32))
    video_id: Mapped[str | None] = mapped_column(String(32))
    video_link: Mapped[str | None] = mapped_column(String(2048))
    repository: Mapped[str | None] = mapped_column(String(2048))
    updated_at: Mapped[int] = mapped_column(BigInteger)
    hidden: Mapped[bool] = mapped_column(default=False)


class Contribution(Base):
    __tablename__ = "activity"
    __table_args__ = (Index("ix_activity_classroom_day", "classroom_id", "day"),)

    id: Mapped[int] = mapped_column(primary_key=True)
    classroom_id: Mapped[int] = mapped_column(ForeignKey("classes.id"))
    member_id: Mapped[int] = mapped_column(ForeignKey("users.id"))
    day: Mapped[str] = mapped_column(String(10))


class Message(Base):
    __tablename__ = "messages"
    __table_args__ = (
        Index("ix_messages_classroom_id_id", "classroom_id", "id"),
        {"sqlite_autoincrement": True},
    )

    id: Mapped[int] = mapped_column(primary_key=True)
    classroom_id: Mapped[int] = mapped_column(ForeignKey("classes.id"))
    sender_id: Mapped[int] = mapped_column(ForeignKey("users.id"))
    body: Mapped[str] = mapped_column(Text)
    sent_at: Mapped[int] = mapped_column(BigInteger)
