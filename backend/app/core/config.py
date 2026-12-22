import os
from typing import Optional

try:
    from dotenv import load_dotenv

    load_dotenv()
except ImportError:
    pass


def _to_bool(value: Optional[str], default: bool = False) -> bool:
    if value is None:
        return default
    return value.strip().lower() in {"1", "true", "yes", "on"}


class Settings:
    """Application settings loaded from environment variables.

    Supabase, Mistral, and Sarvam credentials are all optional in demo mode so
    the GHCI prototype backend starts cleanly with zero external credentials.
    """

    def __init__(self) -> None:
        self.DEMO_MODE: bool = _to_bool(os.getenv("DEMO_MODE"), default=True)
        self.SUPABASE_URL: Optional[str] = os.getenv("SUPABASE_URL") or None
        self.SUPABASE_SECRET_KEY: Optional[str] = (
            os.getenv("SUPABASE_SECRET_KEY") or None
        )
        self.SUPABASE_PUBLISHABLE_KEY: Optional[str] = (
            os.getenv("SUPABASE_PUBLISHABLE_KEY") or None
        )
        self.MISTRAL_API_KEY: Optional[str] = os.getenv("MISTRAL_API_KEY") or None
        self.MISTRAL_MODEL: str = os.getenv("MISTRAL_MODEL", "mistral-small-latest")
        self.SARVAM_API_KEY: Optional[str] = os.getenv("SARVAM_API_KEY") or None

    @property
    def supabase_configured(self) -> bool:
        return bool(self.SUPABASE_URL and self.SUPABASE_SECRET_KEY)

    @property
    def mistral_configured(self) -> bool:
        return bool(self.MISTRAL_API_KEY)

    @property
    def sarvam_configured(self) -> bool:
        return bool(self.SARVAM_API_KEY)


settings = Settings()
