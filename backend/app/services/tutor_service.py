from datetime import datetime, timezone
from typing import List, Optional, Tuple
from uuid import uuid4

import httpx

from app.core.config import settings
from app.repositories.interfaces import CurriculumRepository, SessionRepository
from app.schemas.demo import LanguageCode, TutorMessageOut


class TutorService:
    """AI Tutor service.

    Uses Mistral API server-side when ``MISTRAL_API_KEY`` is configured;
    otherwise falls back cleanly to deterministic bilingual mock answers.
    """

    def __init__(
        self,
        curriculum_repo: CurriculumRepository,
        session_repo: SessionRepository,
    ) -> None:
        self._curriculum = curriculum_repo
        self._sessions = session_repo

    def get_suggestions(
        self, lesson_id: str, language: LanguageCode = "en-IN"
    ) -> List[str]:
        entries = self._curriculum.get_tutor_entries(lesson_id)
        key = "hi_q" if language == "hi-IN" else "en_q"
        return [e[key] for e in entries]

    def _match_mock(
        self, lesson_id: str, question: str, language: LanguageCode
    ) -> Tuple[str, bool]:
        normalized = question.strip().lower()
        entries = self._curriculum.get_tutor_entries(lesson_id)
        is_hi = language == "hi-IN"

        for entry in entries:
            if any(kw.lower() in normalized for kw in entry["keywords"]):
                return (entry["hi_a"] if is_hi else entry["en_a"], True)
            if normalized in {entry["en_q"].lower(), entry["hi_q"].lower()}:
                return (entry["hi_a"] if is_hi else entry["en_a"], True)

        fallback = (
            "अच्छा सवाल है! आप नीचे दिए गए सुझावित प्रश्नों में से कोई एक पूछ सकते हैं।"
            if is_hi
            else "That is a thoughtful question! Try one of the suggested questions about this lesson."
        )
        return (fallback, False)

    def _call_mistral(
        self, lesson_id: str, question: str, language: LanguageCode
    ) -> Optional[str]:
        if not settings.mistral_configured:
            return None
        lang_name = "Hindi" if language == "hi-IN" else "English"
        system_prompt = (
            f"You are Drishti, a kind voice-first tutor for a blind child aged 6 to 10. "
            f"Answer simply in 1-2 short sentences in {lang_name}. "
            f"Lesson context ID: {lesson_id}."
        )
        try:
            response = httpx.post(
                "https://api.mistral.ai/v1/chat/completions",
                headers={
                    "Authorization": f"Bearer {settings.MISTRAL_API_KEY}",
                    "Content-Type": "application/json",
                },
                json={
                    "model": settings.MISTRAL_MODEL,
                    "messages": [
                        {"role": "system", "content": system_prompt},
                        {"role": "user", "content": question},
                    ],
                    "max_tokens": 120,
                    "temperature": 0.4,
                },
                timeout=12.0,
            )
            response.raise_for_status()
            data = response.json()
            return data["choices"][0]["message"]["content"].strip()
        except Exception:
            return None

    def ask(
        self,
        session_id: str,
        lesson_id: str,
        question: str,
        language: LanguageCode = "en-IN",
    ) -> TutorMessageOut:
        now = datetime.now(timezone.utc)
        child_msg = {
            "id": str(uuid4()),
            "sender": "child",
            "spoken_text": question,
            "accessible_text": question,
            "language": language,
            "matched": None,
            "provider": "mock",
            "created_at": now,
        }
        self._sessions.save_tutor_message(session_id, child_msg)

        mistral_reply = self._call_mistral(lesson_id, question, language)
        if mistral_reply:
            answer = mistral_reply
            matched = True
            provider = "mistral"
        else:
            answer, matched = self._match_mock(lesson_id, question, language)
            provider = "mock"

        tutor_msg = {
            "id": str(uuid4()),
            "sender": "tutor",
            "spoken_text": answer,
            "accessible_text": answer,
            "language": language,
            "matched": matched,
            "provider": provider,
            "created_at": datetime.now(timezone.utc),
        }
        self._sessions.save_tutor_message(session_id, tutor_msg)
        return TutorMessageOut(**tutor_msg)

    def get_history(self, session_id: str) -> List[TutorMessageOut]:
        return [
            TutorMessageOut(**m)
            for m in self._sessions.list_tutor_messages(session_id)
        ]
