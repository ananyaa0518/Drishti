from fastapi import APIRouter, HTTPException, Query

from app.repositories.mock_repositories import (
    curriculum_repo,
    progress_repo,
    quiz_repo,
    session_repo,
)
from app.schemas.demo import LanguageCode, QuizAnswerIn
from app.services.progress_service import ProgressService
from app.services.quiz_service import QuizService

router = APIRouter()
_quiz_service = QuizService(quiz_repo)
_progress_service = ProgressService(curriculum_repo, progress_repo, quiz_repo)


@router.get("/lessons/{lesson_id}/quiz")
def get_quiz(
    lesson_id: str,
    language: LanguageCode = Query(default="en-IN"),
):
    try:
        quiz = _quiz_service.get_public_quiz(lesson_id, language)
    except ValueError as exc:
        raise HTTPException(status_code=404, detail=str(exc))
    return {"status": "success", "quiz": quiz.model_dump()}


@router.post("/sessions/{session_id}/quizzes/{lesson_id}/attempts", status_code=201)
def start_quiz_attempt(
    session_id: str,
    lesson_id: str,
    language: LanguageCode = Query(default="en-IN"),
):
    if session_repo.get_session(session_id) is None:
        raise HTTPException(status_code=404, detail="Session not found")
    try:
        attempt = _quiz_service.start_attempt(session_id, lesson_id, language)
    except ValueError as exc:
        raise HTTPException(status_code=404, detail=str(exc))
    return {"status": "success", "attempt": attempt.model_dump(mode="json")}


@router.post("/quiz-attempts/{attempt_id}/answers")
def submit_quiz_answer(attempt_id: str, payload: QuizAnswerIn):
    try:
        feedback = _quiz_service.submit_answer(attempt_id, payload)
    except KeyError as exc:
        raise HTTPException(status_code=404, detail=str(exc))
    except RuntimeError as exc:
        raise HTTPException(status_code=409, detail=str(exc))
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc))
    return {"status": "success", "feedback": feedback.model_dump(mode="json")}


@router.post("/quiz-attempts/{attempt_id}/complete")
def complete_quiz_attempt(attempt_id: str):
    try:
        attempt = _quiz_service.complete_attempt(attempt_id)
    except KeyError as exc:
        raise HTTPException(status_code=404, detail=str(exc))
    except RuntimeError as exc:
        raise HTTPException(status_code=409, detail=str(exc))
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc))

    progress = _progress_service.record_quiz_completed(attempt.lesson_id)
    return {
        "status": "success",
        "attempt": attempt.model_dump(mode="json"),
        "progress": progress.model_dump(mode="json"),
    }
