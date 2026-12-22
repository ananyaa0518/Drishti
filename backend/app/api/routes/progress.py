from fastapi import APIRouter

from app.repositories.mock_repositories import (
    curriculum_repo,
    progress_repo,
    quiz_repo,
)
from app.services.progress_service import ProgressService

router = APIRouter()
_progress_service = ProgressService(curriculum_repo, progress_repo, quiz_repo)


@router.get("/progress")
def get_demo_progress():
    summary = _progress_service.get_summary()
    return {"status": "success", "progress": summary.model_dump(mode="json")}
