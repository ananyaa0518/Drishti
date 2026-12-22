from datetime import datetime, timezone
from uuid import uuid4

from fastapi import APIRouter, HTTPException

from app.repositories.mock_repositories import (
    curriculum_repo,
    progress_repo,
    quiz_repo,
    session_repo,
)
from app.schemas.demo import (
    CheckpointIn,
    LearningMode,
    SessionCreateIn,
    SessionOut,
)
from app.services.progress_service import ProgressService

router = APIRouter()
_progress_service = ProgressService(curriculum_repo, progress_repo, quiz_repo)


@router.post("/sessions", status_code=201)
def create_session(payload: SessionCreateIn):
    if curriculum_repo.get_lesson(payload.lesson_id) is None:
        raise HTTPException(status_code=404, detail="Lesson not found")

    now = datetime.now(timezone.utc)
    raw = {
        "id": str(uuid4()),
        "lesson_id": payload.lesson_id,
        "learning_mode": payload.learning_mode,
        "language": payload.language,
        "section_index": 0,
        "simulation_stage_id": None,
        "started_at": now,
        "updated_at": now,
    }
    session_repo.save_session(raw)
    _progress_service.record_started(payload.lesson_id, payload.learning_mode)
    return {"status": "success", "session": SessionOut(**raw).model_dump(mode="json")}


@router.get("/sessions/{session_id}")
def get_session(session_id: str):
    raw = session_repo.get_session(session_id)
    if raw is None:
        raise HTTPException(status_code=404, detail="Session not found")
    return {"status": "success", "session": SessionOut(**raw).model_dump(mode="json")}


@router.post("/sessions/{session_id}/checkpoints")
def save_checkpoint(session_id: str, payload: CheckpointIn):
    raw = session_repo.get_session(session_id)
    if raw is None:
        raise HTTPException(status_code=404, detail="Session not found")

    raw["learning_mode"] = payload.learning_mode
    raw["section_index"] = payload.section_index
    raw["simulation_stage_id"] = payload.simulation_stage_id
    raw["updated_at"] = datetime.now(timezone.utc)
    session_repo.save_session(raw)

    progress = _progress_service.record_checkpoint(
        lesson_id=raw["lesson_id"],
        mode=payload.learning_mode,
        section_index=payload.section_index,
        completed=payload.completed,
    )
    return {
        "status": "success",
        "session": SessionOut(**raw).model_dump(mode="json"),
        "progress": progress.model_dump(mode="json"),
    }


@router.post("/sessions/{session_id}/modes/{mode}/complete")
def complete_mode(session_id: str, mode: LearningMode):
    raw = session_repo.get_session(session_id)
    if raw is None:
        raise HTTPException(status_code=404, detail="Session not found")

    progress = _progress_service.record_mode_completed(raw["lesson_id"], mode)
    return {
        "status": "success",
        "progress": progress.model_dump(mode="json"),
    }
