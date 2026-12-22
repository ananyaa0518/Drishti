from datetime import datetime, timezone
from typing import List, Optional, Tuple
from uuid import uuid4

import httpx

from app.core.config import settings
from app.repositories.interfaces import CurriculumRepository, SessionRepository
from app.schemas.demo import LanguageCode, TutorMessageOut


class ProviderError(Exception):
    """Structured error raised when a configured external AI/voice provider fails."""

    def __init__(
        self,
        message: str,
        status_code: int = 502,
        code: str = "PROVIDER_ERROR",
    ) -> None:
        super().__init__(message)
        self.message = message
        self.status_code = status_code
        self.code = code


class TutorService:
    """AI Tutor service backed by Mistral API when ``MISTRAL_API_KEY`` is set.

    When no key is configured, falls back deterministically to mock lesson Q&A
    and clearly reports ``provider="mock"``.
    When a key IS configured, provider failures (timeout, 401/403, 429, 5xx)
    raise [ProviderError] rather than silently faking a response.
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

    def _build_lesson_context(self, lesson_id: str, language: LanguageCode) -> str:
        lesson = self._curriculum.get_lesson(lesson_id)
        if not lesson:
            return f"Lesson ID: {lesson_id}"
        title = lesson["title"].get(language) or lesson["title"].get("en-IN", lesson_id)
        description = lesson["description"].get(language) or lesson["description"].get("en-IN", "")
        objectives = "; ".join(lesson.get("learning_objectives", []))
        sections = " | ".join(
            f"{s['title']}: {s['accessible_text']}"
            for s in lesson.get("sections", [])
        )
        return (
            f"Lesson: {title}. "
            f"Summary: {description} "
            f"Objectives: {objectives}. "
            f"Key facts: {sections}"
        )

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
    ) -> str:
        lang_name = "Hindi (Devanagari script)" if language == "hi-IN" else "simple Indian English"
        context = self._build_lesson_context(lesson_id, language)
        system_prompt = (
            "You are Drishti, a warm, encouraging voice-first tutor for a blind child aged 6 to 10. "
            f"Always reply in {lang_name} using 1 to 3 short, easy-to-hear sentences. "
            "Avoid visual-only references like 'look at this picture'. "
            "Ground your answer strictly in the lesson context below.\n"
            f"{context}"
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
                    "max_tokens": 180,
                    "temperature": 0.4,
                },
                timeout=15.0,
            )
        except httpx.TimeoutException:
            raise ProviderError(
                "Mistral tutor request timed out. Please try again.",
                status_code=504,
                code="MISTRAL_TIMEOUT",
            )
        except httpx.RequestError:
            raise ProviderError(
                "Unable to connect to the Mistral tutor service.",
                status_code=502,
                code="MISTRAL_NETWORK_ERROR",
            )

        if response.status_code in {401, 403}:
            raise ProviderError(
                "Mistral credentials were rejected by the provider.",
                status_code=401,
                code="MISTRAL_AUTH_ERROR",
            )
        if response.status_code == 429:
            raise ProviderError(
                "Mistral rate limit reached. Please wait a moment and retry.",
                status_code=429,
                code="MISTRAL_RATE_LIMITED",
            )
        if response.status_code >= 400:
            raise ProviderError(
                "Mistral tutor service returned an error.",
                status_code=502,
                code="MISTRAL_API_ERROR",
            )

        try:
            data = response.json()
            content = data["choices"][0]["message"]["content"].strip()
        except Exception:
            raise ProviderError(
                "Received an unexpected response format from Mistral.",
                status_code=502,
                code="MISTRAL_INVALID_RESPONSE",
            )

        if not content:
            raise ProviderError(
                "Mistral returned an empty response.",
                status_code=502,
                code="MISTRAL_EMPTY_RESPONSE",
            )
        return content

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
            "error_code": None,
            "created_at": now,
        }
        self._sessions.save_tutor_message(session_id, child_msg)

        if settings.mistral_configured:
            answer = self._call_mistral(lesson_id, question, language)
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
            "error_code": None,
            "created_at": datetime.now(timezone.utc),
        }
        self._sessions.save_tutor_message(session_id, tutor_msg)
        return TutorMessageOut(**tutor_msg)

    def get_history(self, session_id: str) -> List[TutorMessageOut]:
        return [
            TutorMessageOut(**m)
            for m in self._sessions.list_tutor_messages(session_id)
        ]
