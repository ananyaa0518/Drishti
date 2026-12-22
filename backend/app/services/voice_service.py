import base64
from pathlib import Path
from typing import Optional

import httpx

from app.core.config import settings
from app.schemas.demo import LanguageCode, VoiceSynthesizeOut, VoiceTranscribeOut
from app.services.tutor_service import ProviderError

_SUPPORTED_AUDIO_EXTENSIONS = {
    ".wav", ".mp3", ".aac", ".flac", ".ogg", ".opus", ".m4a", ".mp4", ".webm",
}
_CONTENT_TYPE_BY_EXT = {
    ".wav": "audio/wav",
    ".mp3": "audio/mpeg",
    ".aac": "audio/aac",
    ".flac": "audio/flac",
    ".ogg": "audio/ogg",
    ".opus": "audio/opus",
    ".m4a": "audio/mp4",
    ".mp4": "audio/mp4",
    ".webm": "audio/webm",
}


class VoiceService:
    """Sarvam AI Speech-to-Text (``saaras:v4``) and Text-to-Speech
    (``bulbul:v4-flash``) server-side integration.

    - Uses the official ``api-subscription-key`` header.
    - Supports Hindi (``hi-IN``) and Indian English (``en-IN``).
    - Never logs or exposes ``SARVAM_API_KEY``.
    - Falls back to explicit ``provider="mock"`` metadata ONLY when no API key
      is configured. Raises [ProviderError] when a configured provider fails.
    """

    def _speaker_for_language(self, language: LanguageCode) -> str:
        if language == "hi-IN":
            return settings.SARVAM_TTS_SPEAKER_HI
        return settings.SARVAM_TTS_SPEAKER_EN

    def transcribe(
        self,
        audio_bytes: bytes,
        language: LanguageCode = "en-IN",
        filename: Optional[str] = None,
    ) -> VoiceTranscribeOut:
        if not audio_bytes:
            return VoiceTranscribeOut(
                transcript="",
                language=language,
                confidence=0.0,
                needs_retry=True,
                provider="mock" if not settings.sarvam_configured else "sarvam",
                note="Empty audio received. Please repeat or type your question.",
            )

        safe_name = filename or "audio.wav"
        ext = Path(safe_name).suffix.lower() or ".wav"
        if ext not in _SUPPORTED_AUDIO_EXTENSIONS:
            raise ProviderError(
                f"Unsupported audio format '{ext}'. Use WAV, MP3, M4A, OGG, FLAC, AAC, or WebM.",
                status_code=400,
                code="UNSUPPORTED_AUDIO_FORMAT",
            )

        if not settings.sarvam_configured:
            return VoiceTranscribeOut(
                transcript="",
                language=language,
                confidence=0.0,
                needs_retry=True,
                provider="mock",
                note="Sarvam STT is not configured in demo mode (no real transcription performed).",
            )

        content_type = _CONTENT_TYPE_BY_EXT.get(ext, "audio/wav")
        try:
            response = httpx.post(
                "https://api.sarvam.ai/speech-to-text",
                headers={"api-subscription-key": settings.SARVAM_API_KEY},
                files={"file": (safe_name, audio_bytes, content_type)},
                data={
                    "model": settings.SARVAM_STT_MODEL,
                    "mode": "transcribe",
                    "language_code": language,
                },
                timeout=20.0,
            )
        except httpx.TimeoutException:
            raise ProviderError(
                "Sarvam STT request timed out. Please try again.",
                status_code=504,
                code="SARVAM_STT_TIMEOUT",
            )
        except httpx.RequestError:
            raise ProviderError(
                "Unable to connect to the Sarvam STT service.",
                status_code=502,
                code="SARVAM_STT_NETWORK_ERROR",
            )

        if response.status_code in {401, 403}:
            raise ProviderError(
                "Sarvam credentials were rejected by the provider.",
                status_code=401,
                code="SARVAM_AUTH_ERROR",
            )
        if response.status_code == 429:
            raise ProviderError(
                "Sarvam STT rate limit reached. Please retry shortly.",
                status_code=429,
                code="SARVAM_RATE_LIMITED",
            )
        if response.status_code >= 400:
            raise ProviderError(
                "Sarvam STT returned an error.",
                status_code=502,
                code="SARVAM_STT_ERROR",
            )

        try:
            data = response.json()
            transcript = str(data.get("transcript", "")).strip()
            detected_lang = data.get("language_code") or language
            if detected_lang not in {"en-IN", "hi-IN"}:
                detected_lang = language
        except Exception:
            raise ProviderError(
                "Received an unexpected response format from Sarvam STT.",
                status_code=502,
                code="SARVAM_STT_INVALID_RESPONSE",
            )

        return VoiceTranscribeOut(
            transcript=transcript,
            language=detected_lang,
            confidence=1.0 if transcript else 0.0,
            needs_retry=not bool(transcript),
            provider="sarvam",
            note=None if transcript else "No clear speech detected. Please try again.",
        )

    def synthesize(
        self,
        spoken_text: str,
        language: LanguageCode = "en-IN",
        speech_speed: float = 1.0,
    ) -> VoiceSynthesizeOut:
        if not settings.sarvam_configured:
            return VoiceSynthesizeOut(
                audio_available=False,
                audio_url=None,
                audio_base64=None,
                content_type=None,
                audio_bytes_length=0,
                spoken_text=spoken_text,
                language=language,
                provider="mock",
                note="Sarvam TTS is not configured in demo mode; no audio generated.",
            )

        speaker = self._speaker_for_language(language)
        try:
            response = httpx.post(
                "https://api.sarvam.ai/text-to-speech",
                headers={
                    "api-subscription-key": settings.SARVAM_API_KEY,
                    "Content-Type": "application/json",
                },
                json={
                    "text": spoken_text,
                    "language_code": language,
                    "model": settings.SARVAM_TTS_MODEL,
                    "speaker": speaker,
                    "pace": max(0.5, min(float(speech_speed), 2.0)),
                    "output_audio_codec": "wav",
                },
                timeout=20.0,
            )
        except httpx.TimeoutException:
            raise ProviderError(
                "Sarvam TTS request timed out. Please try again.",
                status_code=504,
                code="SARVAM_TTS_TIMEOUT",
            )
        except httpx.RequestError:
            raise ProviderError(
                "Unable to connect to the Sarvam TTS service.",
                status_code=502,
                code="SARVAM_TTS_NETWORK_ERROR",
            )

        if response.status_code in {401, 403}:
            raise ProviderError(
                "Sarvam credentials were rejected by the provider.",
                status_code=401,
                code="SARVAM_AUTH_ERROR",
            )
        if response.status_code == 429:
            raise ProviderError(
                "Sarvam TTS rate limit reached. Please retry shortly.",
                status_code=429,
                code="SARVAM_RATE_LIMITED",
            )
        if response.status_code >= 400:
            raise ProviderError(
                "Sarvam TTS returned an error.",
                status_code=502,
                code="SARVAM_TTS_ERROR",
            )

        try:
            data = response.json()
            audios = data.get("audios") or []
            if not audios or not isinstance(audios[0], str):
                raise ValueError("Missing audio payload")
            raw_b64 = audios[0]
            decoded_bytes = base64.b64decode(raw_b64, validate=True)
        except Exception:
            raise ProviderError(
                "Received invalid base64 audio from Sarvam TTS.",
                status_code=502,
                code="SARVAM_TTS_INVALID_AUDIO",
            )

        return VoiceSynthesizeOut(
            audio_available=bool(decoded_bytes),
            audio_url=None,
            audio_base64=raw_b64,
            content_type="audio/wav",
            audio_bytes_length=len(decoded_bytes),
            spoken_text=spoken_text,
            language=language,
            provider="sarvam",
            note=None,
        )
