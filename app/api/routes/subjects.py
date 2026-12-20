
from fastapi import APIRouter, HTTPException
from app.database.supabase import supabase

router = APIRouter()


@router.get("/subjects")
def get_subjects():
    try:
        response = (
            supabase.table("subjects")
            .select("*")
            .eq("is_published", True)
            .order("display_order")
            .execute()
        )

        return {
            "status": "success",
            "subjects": response.data
        }

    except Exception as e:
        print("Supabase error:", str(e))
        raise HTTPException(
            status_code=500,
            detail=str(e)
        )
