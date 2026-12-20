from fastapi import APIRouter, HTTPException, Query
from app.database.supabase import supabase

router = APIRouter()


@router.get("/lessons/{subject_id}")
def get_lessons(
    subject_id: str,
    language: str = Query(default="en-IN")
):
    if language not in ["en-IN", "hi-IN"]:
        raise HTTPException(
            status_code=400,
            detail="Unsupported language"
        )

    try:
        response = (
            supabase.table("lessons")
            .select(
                "id, title, class_level, estimated_minutes, "
                "difficulty, lesson_translations(*)"
            )
            .eq("subject_id", subject_id)
            .eq("is_published", True)
            .execute()
        )

        lessons = []

        for lesson in response.data:
            translations = [
                item for item in lesson.get("lesson_translations", [])
                if item["language_code"] == language
            ]

            if translations:
                translation = translations[0]
                lessons.append({
                    "id": lesson["id"],
                    "title": translation["title"],
                    "explanation": translation["explanation"],
                    "instructions": translation["instructions"],
                    "class_level": lesson["class_level"],
                    "estimated_minutes": lesson["estimated_minutes"],
                    "difficulty": lesson["difficulty"]
                })

        return {
            "status": "success",
            "language": language,
            "lessons": lessons
        }

    except Exception as e:
        print("LESSON API ERROR:", repr(e))
        raise HTTPException(
            status_code=500,
            detail="Unable to retrieve lessons"
        )