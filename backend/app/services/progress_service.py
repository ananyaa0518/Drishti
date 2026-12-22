from datetime import datetime, timezone
from typing import Any, Dict, List

from app.repositories.interfaces import (
    CurriculumRepository,
    ProgressRepository,
    QuizRepository,
)
from app.schemas.demo import (
    LearningMode,
    LessonProgressOut,
    ProgressSummaryOut,
    QuizResultSummaryOut,
)


class ProgressService:
    """Centralized lesson completion policy for demo progress tracking.

    Keeps these states strictly separate:
    - lesson started
    - learning mode completed
    - quiz completed
    - lesson completed (requires >= 1 completed learning mode AND quiz completed)
    """

    def __init__(
        self,
        curriculum_repo: CurriculumRepository,
        progress_repo: ProgressRepository,
        quiz_repo: QuizRepository,
    ) -> None:
        self._curriculum = curriculum_repo
        self._progress = progress_repo
        self._quizzes = quiz_repo

    def _recalculate(self, record: Dict[str, Any]) -> Dict[str, Any]:
        started = bool(record.get("started", False))
        modes = record.get("completed_modes", [])
        quiz_done = bool(record.get("quiz_completed", False))

        pct = 0.0
        if started:
            pct += 0.2
            if modes:
                pct += 0.4
            if quiz_done:
                pct += 0.4

        completed = bool(modes and quiz_done)
        status = "completed" if completed else ("in_progress" if started else "not_started")
        record["completed"] = completed
        record["completion_status"] = status
        record["progress_percentage"] = round(min(pct, 1.0), 2)
        return record

    def _get_or_init(self, lesson_id: str) -> Dict[str, Any]:
        existing = self._progress.get_lesson_progress(lesson_id)
        if existing is not None:
            return existing
        lesson = self._curriculum.get_lesson(lesson_id)
        title = lesson["title"]["en-IN"] if lesson else lesson_id
        return {
            "lesson_id": lesson_id,
            "lesson_title": title,
            "started": False,
            "completed": False,
            "completion_status": "not_started",
            "completed_modes": [],
            "quiz_completed": False,
            "progress_percentage": 0.0,
            "current_learning_mode": None,
            "current_section": 0,
            "last_accessed_at": None,
        }

    def record_started(self, lesson_id: str, mode: LearningMode) -> LessonProgressOut:
        rec = self._get_or_init(lesson_id)
        rec["started"] = True
        rec["current_learning_mode"] = mode
        rec["last_accessed_at"] = datetime.now(timezone.utc)
        saved = self._progress.save_lesson_progress(self._recalculate(rec))
        return LessonProgressOut(**saved)

    def record_checkpoint(
        self, lesson_id: str, mode: LearningMode, section_index: int, completed: bool
    ) -> LessonProgressOut:
        rec = self._get_or_init(lesson_id)
        rec["started"] = True
        rec["current_learning_mode"] = mode
        rec["current_section"] = section_index
        if completed and mode not in rec["completed_modes"]:
            rec["completed_modes"].append(mode)
        rec["last_accessed_at"] = datetime.now(timezone.utc)
        saved = self._progress.save_lesson_progress(self._recalculate(rec))
        return LessonProgressOut(**saved)

    def record_mode_completed(
        self, lesson_id: str, mode: LearningMode
    ) -> LessonProgressOut:
        return self.record_checkpoint(lesson_id, mode, 0, completed=True)

    def record_quiz_completed(self, lesson_id: str) -> LessonProgressOut:
        rec = self._get_or_init(lesson_id)
        rec["started"] = True
        rec["quiz_completed"] = True
        rec["last_accessed_at"] = datetime.now(timezone.utc)
        saved = self._progress.save_lesson_progress(self._recalculate(rec))
        return LessonProgressOut(**saved)

    def get_summary(self) -> ProgressSummaryOut:
        all_records = self._progress.list_all_progress()
        lessons_out: List[LessonProgressOut] = [
            LessonProgressOut(**r) for r in all_records
        ]
        completed_quizzes = [
            QuizResultSummaryOut(
                attempt_id=a["id"],
                lesson_id=a["lesson_id"],
                score=sum(1 for st in a["question_states"].values() if st == "correct"),
                total_questions=len(a["question_states"]),
                skipped_count=sum(
                    1 for st in a["question_states"].values() if st == "skipped"
                ),
                completed_at=a["completed_at"],
            )
            for a in self._quizzes.list_completed_attempts()
        ]
        return ProgressSummaryOut(
            lessons_started=sum(1 for r in lessons_out if r.started),
            lessons_completed=sum(1 for r in lessons_out if r.completed),
            lessons=lessons_out,
            quiz_results=completed_quizzes,
        )
