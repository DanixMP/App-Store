"""Student enrollment and revocable, expiring sessions."""

import hashlib
import re
import secrets
import time
from collections import defaultdict, deque
from dataclasses import dataclass
from threading import Lock
from typing import Annotated

from argon2 import PasswordHasher
from argon2.exceptions import VerifyMismatchError
from fastapi import APIRouter, Depends, HTTPException, Query, Request, Response
from pydantic import BaseModel, ConfigDict, Field, StringConstraints, field_validator, model_validator
from sqlalchemy import delete, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.class_access import accessible_classes
from app.db import get_db
from app.models import Classroom, LoginSession, User

router = APIRouter(tags=["accounts"])
DB = Annotated[Session, Depends(get_db)]
Username = Annotated[str, StringConstraints(strip_whitespace=True, to_lower=True, pattern=r"^[a-z0-9_.]{3,20}$")]
Password = Annotated[str, StringConstraints(min_length=8, max_length=128)]
Name = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=60)]
hasher = PasswordHasher()
_dummy_hash = hasher.hash(secrets.token_urlsafe())
_lifetime = 30 * 24 * 60 * 60
_cookie = "classdrop_session"
_token_format = re.compile(r"[A-Za-z0-9_-]{43}")
_digits = str.maketrans("۰۱۲۳۴۵۶۷۸۹٠١٢٣٤٥٦٧٨٩", "01234567890123456789")
_email = re.compile(r"[^\s@]+@[^\s@]+\.[^\s@]+")
_attempts = defaultdict(deque)
_limit_lock = Lock()


class Credentials(BaseModel):
    model_config = ConfigDict(extra="forbid")
    username: Username
    password: Annotated[str, StringConstraints(min_length=1, max_length=128)]

    @field_validator("username", mode="before")
    @classmethod
    def normalize_username(cls, value):
        return value.strip().lower() if isinstance(value, str) else value


class Registration(Credentials):
    password: Password
    first_name: Name
    last_name: Name
    student_id: str
    class_id: int = Field(gt=0)
    recovery_phone: str | None = Field(default=None, max_length=40)
    recovery_email: str | None = Field(default=None, max_length=254)

    @field_validator("student_id")
    @classmethod
    def normalize_student_id(cls, value):
        value = value.strip().translate(_digits)
        if not re.fullmatch(r"[0-9]{1,24}", value):
            raise ValueError("Invalid student ID")
        return value

    @model_validator(mode="after")
    def validate_recovery(self):
        self.recovery_phone = re.sub(r"[\s()-]", "", (self.recovery_phone or "").translate(_digits)) or None
        self.recovery_email = (self.recovery_email or "").strip() or None
        if self.recovery_phone and not re.fullmatch(r"\+?[0-9]{8,15}", self.recovery_phone):
            raise ValueError("Invalid recovery phone")
        if self.recovery_email and not _email.fullmatch(self.recovery_email):
            raise ValueError("Invalid recovery email")
        if not self.recovery_phone and not self.recovery_email:
            raise ValueError("A recovery contact is required")
        return self


def _rate_limit(request: Request, purpose: str, *, limit: int, window: int):
    key = (request.client.host if request.client else "unknown", purpose)
    now = time.monotonic()
    with _limit_lock:
        for old_key, times in list(_attempts.items()):
            if times[-1] <= now - 3600:
                del _attempts[old_key]
        times = _attempts[key]
        while times and times[0] <= now - window:
            times.popleft()
        if len(times) >= limit:
            raise HTTPException(429, "too_many_attempts")
        times.append(now)


def _browser(request: Request) -> bool:
    # A browser must pass CORS preflight before it can send this header.
    return request.headers.get("X-ClassDrop-Client") == "web"


def _secure_cookie(request: Request) -> bool:
    return request.url.scheme == "https" or request.url.hostname not in {"localhost", "127.0.0.1", "::1"}


def _digest(token: str) -> str:
    return hashlib.sha256(token.encode("ascii")).hexdigest()


def _session(request: Request, db: DB) -> LoginSession:
    if _browser(request):
        token = request.cookies.get(_cookie, "")
    else:
        scheme, _, token = request.headers.get("Authorization", "").partition(" ")
        if scheme.lower() != "bearer":
            token = ""
    if not _token_format.fullmatch(token):
        raise HTTPException(401, "signed_out")
    session = db.get(LoginSession, _digest(token))
    if session is None or session.expires_at <= int(time.time()):
        raise HTTPException(401, "signed_out")
    return session


CurrentSession = Annotated[LoginSession, Depends(_session)]


def _current_user(db: DB, session: CurrentSession) -> User:
    user = db.get(User, session.user_id)
    if user is None or not user.active:
        raise HTTPException(401, "signed_out")
    return user


CurrentUser = Annotated[User, Depends(_current_user)]


@dataclass(frozen=True)
class ClassroomScope:
    user: User
    group: Classroom | None

    @property
    def class_id(self) -> int:
        if self.group is None:
            raise HTTPException(409, "class_required")
        return self.group.id


def _class_scope(db: DB, user: CurrentUser, class_id: Annotated[int | None, Query(gt=0)] = None) -> ClassroomScope:
    if class_id is None:
        group = db.get(Classroom, user.classroom_id) if user.classroom_id is not None else None
    else:
        group = db.scalar(accessible_classes(user).where(Classroom.id == class_id))
        if group is None:
            raise HTTPException(404, "class_unavailable")
    return ClassroomScope(user, group)


ClassScope = Annotated[ClassroomScope, Depends(_class_scope)]


def account(user: User, db: Session, group: Classroom | None = None):
    choices = db.scalars(accessible_classes(user).order_by(Classroom.name)).all() if user.is_staff else []
    if group is None:
        if user.classroom_id is not None:
            group = db.get(Classroom, user.classroom_id)
        elif choices:
            group = choices[0]
    return {
        "id": user.id,
        "class_id": group.id if group is not None else None,
        "class_name": group.name if group is not None else None,
        "class_choices": [dict(id=item.id, name=item.name) for item in choices],
        "professor": user.professor,
        "super_admin": user.super_admin,
        "student_id": user.student_id,
    }


def _sign_in(request: Request, response: Response, db: Session, user: User):
    now = int(time.time())
    token = secrets.token_urlsafe(32)
    db.execute(delete(LoginSession).where(LoginSession.expires_at <= now))
    previous = request.cookies.get(_cookie, "") if _browser(request) else ""
    if _token_format.fullmatch(previous):
        db.execute(delete(LoginSession).where(LoginSession.digest == _digest(previous)))
    db.add(LoginSession(digest=_digest(token), link_id=secrets.token_hex(16),
                        user_id=user.id, expires_at=now + _lifetime))
    result = account(user, db)
    db.commit()
    response.headers["Cache-Control"] = "no-store"
    if _browser(request):
        response.set_cookie(_cookie, token, max_age=_lifetime, httponly=True,
                            secure=_secure_cookie(request), samesite="lax")
    else:
        result["token"] = token
    return result


@router.get("/classes")
def list_classes(db: DB):
    return [dict(id=item.id, name=item.name) for item in db.scalars(select(Classroom).order_by(Classroom.name))]


@router.get("/auth/username-available")
def username_available(u: Username, db: DB, request: Request):
    _rate_limit(request, "username", limit=90, window=60)
    return {"available": db.scalar(select(User.id).where(User.username == u)) is None}


@router.post("/auth/register", status_code=201)
def register(data: Registration, db: DB, request: Request, response: Response):
    _rate_limit(request, "register", limit=40, window=60)
    if db.get(Classroom, data.class_id) is None:
        raise HTTPException(404, "class_unavailable")
    user = User(
        classroom_id=data.class_id, username=data.username, password_hash=hasher.hash(data.password),
        first_name=data.first_name, last_name=data.last_name, student_id=data.student_id,
        recovery_phone=data.recovery_phone, recovery_email=data.recovery_email,
        created_at=int(time.time()), created_via="signup",
    )
    db.add(user)
    try:
        db.flush()
    except IntegrityError:
        db.rollback()
        username_taken = db.scalar(select(User.id).where(User.username == data.username)) is not None
        raise HTTPException(409, "username_taken" if username_taken else "student_id_taken") from None
    return _sign_in(request, response, db, user)


@router.post("/auth/login")
def login(data: Credentials, db: DB, request: Request, response: Response):
    _rate_limit(request, "login", limit=50, window=60)
    _rate_limit(request, f"login:{data.username}", limit=5, window=60)
    user = db.scalar(select(User).where(User.username == data.username))
    try:
        hasher.verify(user.password_hash if user else _dummy_hash, data.password)
    except VerifyMismatchError:
        raise HTTPException(401, "invalid_credentials") from None
    if user is None or not user.active:
        raise HTTPException(401, "invalid_credentials")
    if hasher.check_needs_rehash(user.password_hash):
        user.password_hash = hasher.hash(data.password)
    return _sign_in(request, response, db, user)


@router.get("/me")
def me(scope: ClassScope, db: DB, response: Response):
    response.headers["Cache-Control"] = "no-store"
    return account(scope.user, db, scope.group)


@router.post("/auth/logout", status_code=204)
def logout(request: Request, response: Response, db: DB):
    try:
        session = _session(request, db)
    except HTTPException as error:
        if error.status_code != 401:
            raise
    else:
        db.delete(session)
        db.commit()
    response.delete_cookie(_cookie, secure=_secure_cookie(request), httponly=True, samesite="lax")
