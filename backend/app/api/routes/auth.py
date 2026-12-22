from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel, EmailStr, Field

from app.core.config import settings
from app.core.security import get_current_user
from app.db.supabase import get_supabase_client

router = APIRouter()


class GuardianRegister(BaseModel):
    email: EmailStr
    password: str = Field(min_length=8)


class GuardianLogin(BaseModel):
    email: EmailStr
    password: str


def _require_supabase():
    client = get_supabase_client()
    if client is None:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Guardian authentication is deferred and Supabase is not configured in demo mode.",
        )
    return client


@router.post("/auth/register")
def register_guardian(data: GuardianRegister):
    client = _require_supabase()
    try:
        response = client.auth.sign_up({
            "email": data.email,
            "password": data.password,
        })
        return {
            "status": "success",
            "message": "Registration request processed. Check your email if confirmation is enabled.",
            "user_id": response.user.id if response.user else None,
            "session_created": response.session is not None,
        }
    except Exception:
        raise HTTPException(
            status_code=400,
            detail="Registration failed. Check your details or try another email.",
        )


@router.post("/auth/login")
def login_guardian(data: GuardianLogin):
    if not settings.SUPABASE_URL or not settings.SUPABASE_PUBLISHABLE_KEY:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Guardian login is unavailable because Supabase publishable key is not configured.",
        )
    try:
        from supabase import create_client

        auth_client = create_client(
            settings.SUPABASE_URL,
            settings.SUPABASE_PUBLISHABLE_KEY,
        )
        response = auth_client.auth.sign_in_with_password({
            "email": data.email,
            "password": data.password,
        })
        if not response.session:
            raise HTTPException(
                status_code=401,
                detail="Login unsuccessful. Confirm your email if required.",
            )
        return {
            "status": "success",
            "access_token": response.session.access_token,
            "token_type": "bearer",
            "expires_in": response.session.expires_in,
            "user": {
                "id": response.user.id,
                "email": response.user.email,
            },
        }
    except HTTPException:
        raise
    except Exception:
        raise HTTPException(
            status_code=401,
            detail="Invalid email or password.",
        )


@router.get("/auth/me")
def get_my_profile(user=Depends(get_current_user)):
    return {
        "status": "success",
        "user": {
            "id": user.id,
            "email": user.email,
        },
    }
