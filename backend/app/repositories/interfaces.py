from abc import ABC, abstractmethod
from typing import Any, Dict, List, Optional


class CurriculumRepository(ABC):
    @abstractmethod
    def list_subjects(self) -> List[Dict[str, Any]]:
        raise NotImplementedError

    @abstractmethod
    def get_subject(self, subject_id: str) -> Optional[Dict[str, Any]]:
        raise NotImplementedError

    @abstractmethod
    def list_lessons_by_subject(self, subject_id: str) -> List[Dict[str, Any]]:
        raise NotImplementedError

    @abstractmethod
    def get_lesson(self, lesson_id: str) -> Optional[Dict[str, Any]]:
        raise NotImplementedError

    @abstractmethod
    def get_simulation_stages(self, lesson_id: str) -> List[Dict[str, Any]]:
        raise NotImplementedError

    @abstractmethod
    def get_tutor_entries(self, lesson_id: str) -> List[Dict[str, Any]]:
        raise NotImplementedError


class QuizRepository(ABC):
    @abstractmethod
    def get_quiz_for_lesson(self, lesson_id: str) -> Optional[Dict[str, Any]]:
        raise NotImplementedError

    @abstractmethod
    def save_attempt(self, attempt: Dict[str, Any]) -> Dict[str, Any]:
        raise NotImplementedError

    @abstractmethod
    def get_attempt(self, attempt_id: str) -> Optional[Dict[str, Any]]:
        raise NotImplementedError

    @abstractmethod
    def list_completed_attempts(self) -> List[Dict[str, Any]]:
        raise NotImplementedError


class SessionRepository(ABC):
    @abstractmethod
    def save_session(self, session: Dict[str, Any]) -> Dict[str, Any]:
        raise NotImplementedError

    @abstractmethod
    def get_session(self, session_id: str) -> Optional[Dict[str, Any]]:
        raise NotImplementedError

    @abstractmethod
    def save_tutor_message(
        self, session_id: str, message: Dict[str, Any]
    ) -> Dict[str, Any]:
        raise NotImplementedError

    @abstractmethod
    def list_tutor_messages(self, session_id: str) -> List[Dict[str, Any]]:
        raise NotImplementedError

    @abstractmethod
    def save_simulation_state(
        self, session_id: str, lesson_id: str, state: Dict[str, Any]
    ) -> Dict[str, Any]:
        raise NotImplementedError

    @abstractmethod
    def get_simulation_state(
        self, session_id: str, lesson_id: str
    ) -> Optional[Dict[str, Any]]:
        raise NotImplementedError


class ProgressRepository(ABC):
    @abstractmethod
    def get_lesson_progress(self, lesson_id: str) -> Optional[Dict[str, Any]]:
        raise NotImplementedError

    @abstractmethod
    def save_lesson_progress(self, record: Dict[str, Any]) -> Dict[str, Any]:
        raise NotImplementedError

    @abstractmethod
    def list_all_progress(self) -> List[Dict[str, Any]]:
        raise NotImplementedError
