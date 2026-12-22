
from datetime import datetime, timezone
from typing import List, Tuple
from uuid import uuid4

import httpx

from app.core.config import settings
from app.repositories.interfaces import CurriculumRepository, SessionRepository
from app.schemas.demo import LanguageCode, TutorMessageOut


class ProviderError(Exception):
    """Structured error raised when an AI/voice provider fails."""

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
    """Drishti AI tutor using locally hosted Mistral through Ollama.

    Demo repositories continue to provide lesson and session data.
    If Ollama is unavailable, a ProviderError is raised rather than
    silently returning a fabricated AI response.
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

    def _build_lesson_context(
        self, lesson_id: str, language: LanguageCode
    ) -> str:
        lesson = self._curriculum.get_lesson(lesson_id)

        if not lesson:
            return f"Lesson ID: {lesson_id}"

        title = (
            lesson["title"].get(language)
            or lesson["title"].get("en-IN", lesson_id)
        )

        description = (
            lesson["description"].get(language)
            or lesson["description"].get("en-IN", "")
        )

        objectives = "; ".join(
            lesson.get("learning_objectives", [])
        )

        sections = " | ".join(
            f"{section['title']}: {section['accessible_text']}"
            for section in lesson.get("sections", [])
        )

        return (
            f"Lesson: {title}. "
            f"Summary: {description} "
            f"Objectives: {objectives}. "
            f"Key facts: {sections}"
        )

    def _match_mock(
        self,
        lesson_id: str,
        question: str,
        language: LanguageCode,
    ) -> Tuple[str, bool]:

        normalized = question.strip().lower()
        entries = self._curriculum.get_tutor_entries(lesson_id)
        is_hi = language == "hi-IN"

        for entry in entries:
            if any(
                keyword.lower() in normalized
                for keyword in entry["keywords"]
            ):
                return (
                    entry["hi_a"] if is_hi else entry["en_a"],
                    True,
                )

            if normalized in {
                entry["en_q"].lower(),
                entry["hi_q"].lower(),
            }:
                return (
                    entry["hi_a"] if is_hi else entry["en_a"],
                    True,
                )

        fallback = (
            "अच्छा सवाल है! आप नीचे दिए गए सुझावित प्रश्नों में से कोई एक पूछ सकते हैं।"
            if is_hi
            else "That is a thoughtful question! Try one of the suggested questions about this lesson."
        )

        return fallback, False

    def _call_ollama(
        self,
        lesson_id: str,
        language: LanguageCode,
        history: list,
    ) -> str:

        lang_name = (
            "Hindi using Devanagari script"
            if language == "hi-IN"
            else "simple Indian English"
        )

        context = self._build_lesson_context(
            lesson_id,
            language,
        )

        system_prompt = (
            "You are Drishti, a warm, patient and encouraging "
            "voice-first learning tutor for a blind child aged 6 to 10. "
            f"Always reply in {lang_name}. "
            "Use 1 to 3 short, simple, easy-to-understand sentences. "
            "Use familiar examples from everyday life. "
            "Avoid visual-only instructions such as 'look at this picture'. "
            "Never assume the child can see. "
            "Encourage curiosity and make learning enjoyable. "
            "Stay grounded in the lesson context. "
            "If a question is unrelated to the lesson, gently guide "
            "the child back to the lesson.\n\n"
            f"LESSON CONTEXT:\n{context}"
        )

        messages = [
            {
                "role": "system",
                "content": system_prompt,
            }
        ]

        # Keep the most recent conversation messages.
        # The current child question is already stored in history.
        for message in history[-10:]:
            sender = message.get("sender")

            if sender == "child":
                role = "user"
            elif sender == "tutor":
                role = "assistant"
            else:
                continue

            content = (
                message.get("spoken_text")
                or message.get("accessible_text")
                or ""
            )

            if content.strip():
                messages.append(
                    {
                        "role": role,
                        "content": content,
                    }
                )

        try:
            response = httpx.post(
                f"{settings.OLLAMA_BASE_URL.rstrip('/')}/api/chat",
                json={
                    "model": settings.OLLAMA_MODEL,
                    "messages": messages,
                    "stream": False,
                    "options": {
                        "temperature": 0.4,
                        "num_predict": 500,
                    },
                },
                timeout=120.0,
            )

        except httpx.TimeoutException:
            raise ProviderError(
                "Local Mistral took too long to respond. Please try again.",
                status_code=504,
                code="OLLAMA_TIMEOUT",
            )

        except httpx.RequestError:
            raise ProviderError(
                "Unable to connect to the local Ollama service. "
                "Please make sure Ollama is running.",
                status_code=503,
                code="OLLAMA_CONNECTION_ERROR",
            )

        if response.status_code >= 400:
            raise ProviderError(
                "Ollama returned an error while generating the tutor response.",
                status_code=502,
                code="OLLAMA_API_ERROR",
            )

        try:
            data = response.json()
            content = data["message"]["content"].strip()

        except (ValueError, KeyError, TypeError, AttributeError):
            raise ProviderError(
                "Received an unexpected response from the local Mistral model.",
                status_code=502,
                code="OLLAMA_INVALID_RESPONSE",
            )

        if not content:
            raise ProviderError(
                "The local Mistral model returned an empty response.",
                status_code=502,
                code="OLLAMA_EMPTY_RESPONSE",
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
            "provider": "user",
            "error_code": None,
            "created_at": now,
        }

        self._sessions.save_tutor_message(
            session_id,
            child_msg,
        )

        if settings.ollama_configured:
            history = self._sessions.list_tutor_messages(
                session_id
            )

            answer = self._call_ollama(
                lesson_id,
                language,
                history,
            )

            matched = False
            provider = "ollama"

        else:
            answer, matched = self._match_mock(
                lesson_id,
                question,
                language,
            )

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

        self._sessions.save_tutor_message(
            session_id,
            tutor_msg,
        )

        return TutorMessageOut(**tutor_msg)

    def get_history(
        self,
        session_id: str,
    ) -> List[TutorMessageOut]:

        return [
            TutorMessageOut(**message)
            for message in self._sessions.list_tutor_messages(
                session_id
            )
        ]
