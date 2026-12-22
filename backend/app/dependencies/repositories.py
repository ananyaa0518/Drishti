
from app.repositories.interfaces import (
    CurriculumRepository,
    QuizRepository,
    SessionRepository,
    ProgressRepository,
)

from app.repositories.mock_repositories import (
    curriculum_repo,
    quiz_repo,
    session_repo,
    progress_repo,
)


def get_curriculum_repository() -> CurriculumRepository:
    return curriculum_repo


def get_quiz_repository() -> QuizRepository:
    return quiz_repo


def get_session_repository() -> SessionRepository:
    return session_repo


def get_progress_repository() -> ProgressRepository:
    return progress_repo
