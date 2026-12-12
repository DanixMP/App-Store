"""Provision classroom accounts and perform instructor-assisted recovery."""

import time
from argparse import ArgumentParser
from getpass import getpass, getuser

from pydantic import TypeAdapter, ValidationError
from sqlalchemy import delete, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.db import get_engine
from app.models import Classroom, LoginSession, User
from app.routers.auth import Name, Password, Username, hasher


def main():
    parser = ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    create_class = commands.add_parser("create-class")
    create_class.add_argument("name")
    professor = commands.add_parser("create-professor")
    professor.add_argument("class_id", type=int)
    super_admin = commands.add_parser("create-super-admin")
    for create_account in (professor, super_admin):
        create_account.add_argument("username")
        create_account.add_argument("first_name")
        create_account.add_argument("last_name")
    reset = commands.add_parser("reset-password", help="Use after verifying the account holder's identity.")
    reset.add_argument("username")
    args = parser.parse_args()

    with Session(get_engine()) as db:
        try:
            if args.command == "create-class":
                name = args.name.strip()
                if not 1 <= len(name) <= 100:
                    parser.error("Class name must have 1–100 characters.")
                item = Classroom(name=name)
                db.add(item)
                db.flush()
                result = f"Created class {item.id}: {item.name}"
            else:
                username = TypeAdapter(Username).validate_python(args.username.strip().lower())
                if args.command in {"create-professor", "create-super-admin"}:
                    is_professor = args.command == "create-professor"
                    class_id = args.class_id if is_professor else None
                    if is_professor and db.get(Classroom, class_id) is None:
                        parser.error("Class not found.")
                    try:
                        operator = getuser()
                    except (ImportError, KeyError, OSError):
                        operator = None
                    user = User(
                        classroom_id=class_id, username=username,
                        professor=is_professor, super_admin=not is_professor,
                        first_name=TypeAdapter(Name).validate_python(args.first_name),
                        last_name=TypeAdapter(Name).validate_python(args.last_name),
                        created_at=int(time.time()), created_via="cli", created_by=operator,
                    )
                    db.add(user)
                    role = "instructor" if is_professor else "super admin"
                    result = f"Created {role} {username}."
                else:
                    user = db.scalar(select(User).where(User.username == username))
                    if user is None:
                        parser.error("Account not found.")
                    db.execute(delete(LoginSession).where(LoginSession.user_id == user.id))
                    result = f"Password changed and sessions revoked for {username}."
                password = TypeAdapter(Password).validate_python(getpass("New password: "))
                if password != getpass("Confirm password: "):
                    parser.error("Passwords do not match.")
                user.password_hash = hasher.hash(password)
            db.commit()
        except (IntegrityError, ValidationError):
            parser.error("Use a unique class name or username, nonempty names, and a password of 8–128 characters.")
        print(result)


if __name__ == "__main__":
    main()
