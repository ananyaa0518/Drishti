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

    All third-party credentials are read exclusively on the backend and are
    never returned in API responses or logs.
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
        self.GNANI_API_KEY: Optional[str] = os.getenv("GNANI_API_KEY") or None
        self.SARVAM_STT_MODEL: str = os.getenv("SARVAM_STT_MODEL", "saaras:v4")
        self.SARVAM_TTS_MODEL: str = os.getenv("SARVAM_TTS_MODEL", "bulbul:v4-flash")
        self.SARVAM_TTS_SPEAKER_EN: str = os.getenv(
            "SARVAM_TTS_SPEAKER_EN", "simran_en_customer"
        )
        self.SARVAM_TTS_SPEAKER_HI: str = os.getenv(
            "SARVAM_TTS_SPEAKER_HI", "simran_en_customer"
        )
        self.OLLAMA_BASE_URL: str = os.getenv(
            "OLLAMA_BASE_URL",
            "http://localhost:11434"
    )

        self.OLLAMA_MODEL: str = os.getenv(
            "OLLAMA_MODEL",
            "mistral:latest"
        )

    @property
    def supabase_configured(self) -> bool:
        return bool(self.SUPABASE_URL and self.SUPABASE_SECRET_KEY)

    @property
    def gnani_configured(self) -> bool:
        return bool(self.GNANI_API_KEY)

    @property
    def mistral_configured(self) -> bool:
        return bool(self.MISTRAL_API_KEY)

    @property
    def sarvam_configured(self) -> bool:
        return bool(self.SARVAM_API_KEY)
    
    @property
    def ollama_configured(self) -> bool:
        return bool(self.OLLAMA_BASE_URL and self.OLLAMA_MODEL)


settings = Settings()
