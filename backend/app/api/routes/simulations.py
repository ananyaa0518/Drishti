from fastapi import APIRouter, HTTPException

from app.repositories.mock_repositories import (
    curriculum_repo,
    progress_repo,
    quiz_repo,
    session_repo,
)
from app.schemas.demo import SimulationActionIn
from app.services.progress_service import ProgressService
from app.services.simulation_service import SimulationService

router = APIRouter()
_sim_service = SimulationService(curriculum_repo, session_repo)
_progress_service = ProgressService(curriculum_repo, progress_repo, quiz_repo)


@router.get("/sessions/{session_id}/simulations/{lesson_id}")
def get_simulation(session_id: str, lesson_id: str):
    if session_repo.get_session(session_id) is None:
        raise HTTPException(status_code=404, detail="Session not found")
    try:
        state = _sim_service.get_state(session_id, lesson_id)
    except ValueError as exc:
        raise HTTPException(status_code=404, detail=str(exc))
    return {"status": "success", "simulation": state.model_dump()}


@router.post("/sessions/{session_id}/simulations/{lesson_id}/actions")
def apply_simulation_action(
    session_id: str,
    lesson_id: str,
    payload: SimulationActionIn,
):
    if session_repo.get_session(session_id) is None:
        raise HTTPException(status_code=404, detail="Session not found")
    try:
        result = _sim_service.apply_action(session_id, lesson_id, payload)
    except ValueError as exc:
        raise HTTPException(status_code=400, detail=str(exc))

    if result.state.completed:
        _progress_service.record_mode_completed(lesson_id, "explore")
    return {"status": "success", "result": result.model_dump()}
