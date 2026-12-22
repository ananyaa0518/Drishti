from fastapi import APIRouter

from app.repositories.mock_repositories import curriculum_repo
from app.schemas.demo import SubjectOut

router = APIRouter()


@router.get("/subjects")
def get_subjects():
    subjects = [SubjectOut(**s) for s in curriculum_repo.list_subjects()]
    return {
        "status": "success",
        "subjects": [s.model_dump() for s in subjects],
    }
