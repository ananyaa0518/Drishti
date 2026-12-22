from fastapi import APIRouter, HTTPException, Query

from app.repositories.mock_repositories import curriculum_repo
from app.schemas.demo import (
    LanguageCode,
    LessonDetailOut,
    LessonSectionOut,
    LessonSummaryOut,
)

router = APIRouter()


@router.get("/lessons/{subject_id}")
def get_lessons(
    subject_id: str,
    language: LanguageCode = Query(default="en-IN"),
):
    if curriculum_repo.get_subject(subject_id) is None:
        raise HTTPException(status_code=404, detail="Subject not found")

    items = curriculum_repo.list_lessons_by_subject(subject_id)
    lessons = [
        LessonSummaryOut(
            id=l["id"],
            subject_id=l["subject_id"],
            title=l["title"][language],
            description=l["description"][language],
            class_level=l["class_level"],
            estimated_minutes=l["estimated_minutes"],
            display_order=l["display_order"],
            supported_languages=l["supported_languages"],
            spoken_text=l["spoken_text"][language],
            accessible_text=l["accessible_text"][language],
        ).model_dump()
        for l in items
    ]
    return {
        "status": "success",
        "language": language,
        "lessons": lessons,
    }


@router.get("/lesson/{lesson_id}")
def get_lesson_detail(
    lesson_id: str,
    language: LanguageCode = Query(default="en-IN"),
):
    lesson = curriculum_repo.get_lesson(lesson_id)
    if lesson is None:
        raise HTTPException(status_code=404, detail="Lesson not found")

    detail = LessonDetailOut(
        id=lesson["id"],
        subject_id=lesson["subject_id"],
        title=lesson["title"][language],
        description=lesson["description"][language],
        class_level=lesson["class_level"],
        estimated_minutes=lesson["estimated_minutes"],
        display_order=lesson["display_order"],
        supported_languages=lesson["supported_languages"],
        spoken_text=lesson["spoken_text"][language],
        accessible_text=lesson["accessible_text"][language],
        learning_objectives=lesson["learning_objectives"],
        tactile_prep_spoken=lesson.get("tactile_prep_spoken"),
        tactile_prep_accessible=lesson.get("tactile_prep_accessible"),
        available_modes=lesson["available_modes"],
        sections=[LessonSectionOut(**s) for s in lesson["sections"]],
        has_simulation=bool(curriculum_repo.get_simulation_stages(lesson_id)),
    )
    return {
        "status": "success",
        "lesson": detail.model_dump(),
    }
