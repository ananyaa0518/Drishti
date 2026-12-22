
from fastapi import APIRouter, Depends

from app.dependencies.repositories import get_curriculum_repository
from app.repositories.interfaces import CurriculumRepository
from app.schemas.demo import SubjectOut

router = APIRouter()


@router.get("/subjects")
def get_subjects(
    curriculum_repo: CurriculumRepository = Depends(
        get_curriculum_repository
    ),
):
    subjects = [
        SubjectOut(**subject)
        for subject in curriculum_repo.list_subjects()
    ]

    return {
        "status": "success",
        "subjects": [subject.model_dump() for subject in subjects],
    }
