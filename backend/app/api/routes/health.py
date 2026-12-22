from fastapi import APIRouter

from app.core.config import settings

router = APIRouter()


@router.get("/health")
def health_check():
    return {
        "status": "success",
        "message": "Drishti backend is running",
        "service": "FastAPI",
        "demo_mode": settings.DEMO_MODE,
        "providers": {
            "supabase_configured": settings.supabase_configured,
            "mistral_configured": settings.mistral_configured,
            "sarvam_configured": settings.sarvam_configured,
        },
    }
