"""Application configuration loaded from environment variables or `.env`."""

from functools import lru_cache
from pathlib import Path

from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """Runtime settings for the API."""

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    app_name: str = "Class App Store API"
    api_prefix: str = "/api/v1"
    database_url: str = "sqlite:///./data/class_app_store.db"
    uploads_dir: Path = Path("./data/uploads")
    sql_echo: bool = False
    cors_origins: list[str] = [
        "http://localhost:3000",
        "http://127.0.0.1:3000",
    ]


@lru_cache
def get_settings() -> Settings:
    """Return one cached settings object per process."""

    return Settings()
