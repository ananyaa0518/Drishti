from datetime import datetime, timezone
from typing import Any, Dict
from uuid import uuid4

from app.repositories.interfaces import QuizRepository
from app.schemas.demo import (
    LanguageCode,
    QuizAnswerFeedbackOut,
    QuizAnswerIn,
    QuizAttemptOut,
    QuizOut,
    QuizQuestionOut,
)


class QuizService:
    """Deterministic quiz & scoring service.

    Rules:
    - Every question is worth 1 point.
    - Correct answer (first try or after retry) earns 1 point.
    - Incorrect answer does not deduct points and does not reveal the answer.
    - Skip earns 0 points and is tracked separately from incorrect attempts.
    - Quiz completes only when every question is ``correct`` or ``skipped``.
    """

    def __init__(self, quiz_repo: QuizRepository) -> None:
        self._quizzes = quiz_repo

    def get_public_quiz(
        self, lesson_id: str, language: LanguageCode = "en-IN"
    ) -> QuizOut:
        quiz = self._quizzes.get_quiz_for_lesson(lesson_id)
        if quiz is None:
            raise ValueError(f"No quiz found for lesson '{lesson_id}'.")
        is_hi = language == "hi-IN"
        questions = [
            QuizQuestionOut(
                id=q["id"],
                lesson_id=lesson_id,
                spoken_text=q["hi_text"] if is_hi else q["en_text"],
                accessible_text=q["hi_text"] if is_hi else q["en_text"],
                options=q["hi_options"] if is_hi else q["en_options"],
            )
            for q in quiz["questions"]
        ]
        return QuizOut(
            quiz_id=quiz["quiz_id"],
            lesson_id=lesson_id,
            title=quiz["title"][language],
            language=language,
            total_questions=len(questions),
            questions=questions,
        )

    def _to_attempt_out(self, raw: Dict[str, Any]) -> QuizAttemptOut:
        states = raw["question_states"]
        score = sum(1 for st in states.values() if st == "correct")
        skipped = sum(1 for st in states.values() if st == "skipped")
        return QuizAttemptOut(
            id=raw["id"],
            session_id=raw["session_id"],
            quiz_id=raw["quiz_id"],
            lesson_id=raw["lesson_id"],
            language=raw["language"],
            current_index=raw["current_index"],
            total_questions=len(states),
            score=score,
            skipped_count=skipped,
            question_states=states,
            completed=raw["completed"],
            completed_at=raw.get("completed_at"),
        )

    def start_attempt(
        self, session_id: str, lesson_id: str, language: LanguageCode = "en-IN"
    ) -> QuizAttemptOut:
        quiz = self._quizzes.get_quiz_for_lesson(lesson_id)
        if quiz is None:
            raise ValueError(f"No quiz found for lesson '{lesson_id}'.")

        raw = {
            "id": str(uuid4()),
            "session_id": session_id,
            "quiz_id": quiz["quiz_id"],
            "lesson_id": lesson_id,
            "language": language,
            "current_index": 0,
            "question_states": {q["id"]: "unanswered" for q in quiz["questions"]},
            "completed": False,
            "completed_at": None,
        }
        self._quizzes.save_attempt(raw)
        return self._to_attempt_out(raw)

    def submit_answer(
        self, attempt_id: str, payload: QuizAnswerIn
    ) -> QuizAnswerFeedbackOut:
        raw = self._quizzes.get_attempt(attempt_id)
        if raw is None:
            raise KeyError("Quiz attempt not found.")
        if raw["completed"]:
            raise RuntimeError("Quiz attempt is already completed.")

        quiz = self._quizzes.get_quiz_for_lesson(raw["lesson_id"])
        question = next(
            (q for q in quiz["questions"] if q["id"] == payload.question_id),
            None,
        )
        if question is None:
            raise ValueError("Question does not belong to this quiz.")

        is_hi = raw["language"] == "hi-IN"
        states = raw["question_states"]

        if payload.skip:
            states[question["id"]] = "skipped"
            is_correct = False
            can_retry = False
            feedback = (
                "कोई बात नहीं, इस प्रश्न को छोड़ दिया गया। आगे बढ़ते हैं!"
                if is_hi
                else "No problem! Question skipped. Let us move to the next one."
            )
            status = "skipped"
        else:
            expected = question["hi_answer"] if is_hi else question["en_answer"]
            if payload.selected_option == expected:
                states[question["id"]] = "correct"
                is_correct = True
                can_retry = False
                exp = question["hi_exp"] if is_hi else question["en_exp"]
                feedback = (
                    f"शाबाश! बिल्कुल सही। {exp}"
                    if is_hi
                    else f"Great job! That is correct. {exp}"
                )
                status = "correct"
            else:
                states[question["id"]] = "incorrect_attempt"
                is_correct = False
                can_retry = True
                hint = question["hi_hint"] if is_hi else question["en_hint"]
                feedback = (
                    f"अच्छा प्रयास! संकेत: {hint}"
                    if is_hi
                    else f"Good try! Not quite yet. Hint: {hint}"
                )
                status = "incorrect_attempt"

        # Advance index to next unresolved question if current is resolved.
        q_ids = [q["id"] for q in quiz["questions"]]
        if status in {"correct", "skipped"}:
            next_idx = next(
                (i for i, qid in enumerate(q_ids) if states[qid] not in {"correct", "skipped"}),
                raw["current_index"],
            )
            raw["current_index"] = next_idx

        self._quizzes.save_attempt(raw)
        return QuizAnswerFeedbackOut(
            question_id=question["id"],
            status=status,
            is_correct=is_correct,
            can_retry=can_retry,
            spoken_text=feedback,
            accessible_text=feedback,
            attempt=self._to_attempt_out(raw),
        )

    def complete_attempt(self, attempt_id: str) -> QuizAttemptOut:
        raw = self._quizzes.get_attempt(attempt_id)
        if raw is None:
            raise KeyError("Quiz attempt not found.")
        if raw["completed"]:
            raise RuntimeError("Quiz attempt is already completed.")

        unresolved = [
            qid for qid, st in raw["question_states"].items()
            if st not in {"correct", "skipped"}
        ]
        if unresolved:
            raise ValueError(
                "All questions must be answered correctly or skipped before completing the quiz."
            )

        raw["completed"] = True
        raw["completed_at"] = datetime.now(timezone.utc)
        self._quizzes.save_attempt(raw)
        return self._to_attempt_out(raw)
