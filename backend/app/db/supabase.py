from typing import Any, Optional

from app.core.config import settings

_supabase_client: Optional[Any] = None


def get_supabase_client() -> Optional[Any]:
    """Lazily initializes and returns the Supabase client if configured.

    Returns ``None`` in demo mode when credentials or the ``supabase`` package
    are unavailable, so application startup never fails without Supabase.
    """
    global _supabase_client
    if _supabase_client is not None:
        return _supabase_client

    if not settings.supabase_configured:
        return None

    try:
        from supabase import create_client

        _supabase_client = create_client(
            settings.SUPABASE_URL,
            settings.SUPABASE_SECRET_KEY,
        )
        return _supabase_client
    except Exception:
        return None


# Backwards-compatible module-level reference (None when unconfigured).
supabase: Optional[Any] = get_supabase_client()
