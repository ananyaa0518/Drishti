from typing import Any, Dict, List, Optional

from app.repositories.interfaces import (
    CurriculumRepository,
    ProgressRepository,
    QuizRepository,
    SessionRepository,
)
from app.repositories.mock_data import (
    LESSONS,
    QUIZZES,
    SIMULATIONS,
    SUBJECTS,
    TUTOR_ENTRIES,
)


class InMemoryCurriculumRepository(CurriculumRepository):
    def list_subjects(self) -> List[Dict[str, Any]]:
        return sorted(SUBJECTS, key=lambda s: s["display_order"])

    def get_subject(self, subject_id: str) -> Optional[Dict[str, Any]]:
        return next((s for s in SUBJECTS if s["id"] == subject_id), None)

    def list_lessons_by_subject(self, subject_id: str) -> List[Dict[str, Any]]:
        items = [l for l in LESSONS.values() if l["subject_id"] == subject_id]
        return sorted(items, key=lambda l: l["display_order"])

    def get_lesson(self, lesson_id: str) -> Optional[Dict[str, Any]]:
        return LESSONS.get(lesson_id)

    def get_simulation_stages(self, lesson_id: str) -> List[Dict[str, Any]]:
        return SIMULATIONS.get(lesson_id, [])

    def get_tutor_entries(self, lesson_id: str) -> List[Dict[str, Any]]:
        return TUTOR_ENTRIES.get(lesson_id, TUTOR_ENTRIES["les-water-cycle"])


class InMemoryQuizRepository(QuizRepository):
    def __init__(self) -> None:
        self._attempts: Dict[str, Dict[str, Any]] = {}

    def get_quiz_for_lesson(self, lesson_id: str) -> Optional[Dict[str, Any]]:
        return QUIZZES.get(lesson_id)

    def save_attempt(self, attempt: Dict[str, Any]) -> Dict[str, Any]:
        self._attempts[attempt["id"]] = attempt
        return attempt

    def get_attempt(self, attempt_id: str) -> Optional[Dict[str, Any]]:
        return self._attempts.get(attempt_id)

    def list_completed_attempts(self) -> List[Dict[str, Any]]:
        completed = [a for a in self._attempts.values() if a.get("completed")]
        completed.sort(
            key=lambda a: a.get("completed_at") or "",
            reverse=True,
        )
        return completed


class InMemorySessionRepository(SessionRepository):
    def __init__(self) -> None:
        self._sessions: Dict[str, Dict[str, Any]] = {}
        self._tutor_messages: Dict[str, List[Dict[str, Any]]] = {}
        self._simulations: Dict[str, Dict[str, Any]] = {}

    def save_session(self, session: Dict[str, Any]) -> Dict[str, Any]:
        self._sessions[session["id"]] = session
        return session

    def get_session(self, session_id: str) -> Optional[Dict[str, Any]]:
        return self._sessions.get(session_id)

    def save_tutor_message(
        self, session_id: str, message: Dict[str, Any]
    ) -> Dict[str, Any]:
        self._tutor_messages.setdefault(session_id, []).append(message)
        return message

    def list_tutor_messages(self, session_id: str) -> List[Dict[str, Any]]:
        return list(self._tutor_messages.get(session_id, []))

    def save_simulation_state(
        self, session_id: str, lesson_id: str, state: Dict[str, Any]
    ) -> Dict[str, Any]:
        self._simulations[f"{session_id}:{lesson_id}"] = state
        return state

    def get_simulation_state(
        self, session_id: str, lesson_id: str
    ) -> Optional[Dict[str, Any]]:
        return self._simulations.get(f"{session_id}:{lesson_id}")


class InMemoryProgressRepository(ProgressRepository):
    def __init__(self) -> None:
        self._progress: Dict[str, Dict[str, Any]] = {}

    def get_lesson_progress(self, lesson_id: str) -> Optional[Dict[str, Any]]:
        return self._progress.get(lesson_id)

    def save_lesson_progress(self, record: Dict[str, Any]) -> Dict[str, Any]:
        self._progress[record["lesson_id"]] = record
        return record

    def list_all_progress(self) -> List[Dict[str, Any]]:
        return list(self._progress.values())


# Shared singleton demo container (swappable with Supabase repos later).
curriculum_repo = InMemoryCurriculumRepository()
quiz_repo = InMemoryQuizRepository()
session_repo = InMemorySessionRepository()
progress_repo = InMemoryProgressRepository()
