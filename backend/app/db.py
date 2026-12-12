"""SQLite engine and per-request transactions."""

from functools import lru_cache
from pathlib import Path

from sqlalchemy import create_engine, event, make_url
from sqlalchemy.orm import Session

from app.config import get_settings


@lru_cache
def get_engine():
    settings = get_settings()
    url = make_url(settings.database_url)
    if url.get_backend_name() != "sqlite":
        raise ValueError("ClassDrop requires a SQLite database URL.")
    if url.database and url.database != ":memory:":
        Path(url.database).parent.mkdir(parents=True, exist_ok=True)
    engine = create_engine(url, echo=settings.sql_echo, connect_args={"timeout": 20})

    @event.listens_for(engine, "connect")
    def sqlite_options(connection, _):
        cursor = connection.cursor()
        cursor.execute("PRAGMA foreign_keys=ON")
        cursor.execute("PRAGMA journal_mode=WAL")
        cursor.close()

    return engine


def get_db():
    with Session(get_engine()) as db:
        yield db
