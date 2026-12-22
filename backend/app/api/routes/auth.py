
from fastapi import APIRouter, HTTPException
from pydantic import BaseModel, EmailStr, Field
from supabase import create_client

from app.core.config import settings
from app.database.supabase import supabase
from fastapi import Depends
from app.core.security import get_current_user
router = APIRouter()


class GuardianRegister(BaseModel):
    email: EmailStr
    password: str = Field(min_length=8)


class GuardianLogin(BaseModel):
    email: EmailStr
    password: str


@router.post("/auth/register")
def register_guardian(data: GuardianRegister):
    try:
        response = supabase.auth.sign_up({
            "email": data.email,
            "password": data.password
        })

        return {
            "status": "success",
            "message": "Registration request processed. Check your email if confirmation is enabled.",
            "user_id": response.user.id if response.user else None,
            "session_created": response.session is not None
        }

    except Exception:
        raise HTTPException(
            status_code=400,
            detail="Registration failed. Check your details or try another email."
        )


@router.post("/auth/login")
def login_guardian(data: GuardianLogin):
    try:
        auth_client = create_client(
            settings.SUPABASE_URL,
            settings.SUPABASE_PUBLISHABLE_KEY
        )

        response = auth_client.auth.sign_in_with_password({
            "email": data.email,
            "password": data.password
        })

        if not response.session:
            raise HTTPException(
                status_code=401,
                detail="Login unsuccessful. Confirm your email if required."
            )

        return {
            "status": "success",
            "access_token": response.session.access_token,
            "token_type": "bearer",
            "expires_in": response.session.expires_in,
            "user": {
                "id": response.user.id,
                "email": response.user.email
            }
        }

    except HTTPException:
        raise

    except Exception:
        raise HTTPException(
            status_code=401,
            detail="Invalid email or password."
        )

@router.get("/auth/me")
def get_my_profile(user=Depends(get_current_user)):
    return {
        "status": "success",
        "user": {
            "id": user.id,
            "email": user.email
        }
    }