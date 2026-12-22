from fastapi import APIRouter, HTTPException, Query

from app.repositories.mock_repositories import curriculum_repo, session_repo
from app.schemas.demo import LanguageCode, TutorHistoryOut, TutorMessageIn
from app.services.tutor_service import ProviderError, TutorService

router = APIRouter()
_tutor_service = TutorService(curriculum_repo, session_repo)


@router.get("/tutor/suggestions/{lesson_id}")
def get_tutor_suggestions(
    lesson_id: str,
    language: LanguageCode = Query(default="en-IN"),
):
    if curriculum_repo.get_lesson(lesson_id) is None:
        raise HTTPException(status_code=404, detail="Lesson not found")
    return {
        "status": "success",
        "lesson_id": lesson_id,
        "language": language,
        "suggestions": _tutor_service.get_suggestions(lesson_id, language),
    }


@router.post("/sessions/{session_id}/tutor/messages", status_code=201)
def ask_tutor(session_id: str, payload: TutorMessageIn):
    session = session_repo.get_session(session_id)
    if session is None:
        raise HTTPException(status_code=404, detail="Session not found")

    try:
        reply = _tutor_service.ask(
            session_id=session_id,
            lesson_id=session["lesson_id"],
            question=payload.message_text,
            language=payload.language,
        )
    except ProviderError as exc:
        raise HTTPException(status_code=exc.status_code, detail=exc.message)
    return {"status": "success", "reply": reply.model_dump(mode="json")}


@router.get("/sessions/{session_id}/tutor/messages")
def get_tutor_history(session_id: str):
    session = session_repo.get_session(session_id)
    if session is None:
        raise HTTPException(status_code=404, detail="Session not found")

    history = TutorHistoryOut(
        session_id=session_id,
        lesson_id=session["lesson_id"],
        messages=_tutor_service.get_history(session_id),
    )
    return {"status": "success", "history": history.model_dump(mode="json")}
