from typing import Optional

from app.core.config import settings
from app.schemas.demo import LanguageCode, VoiceSynthesizeOut, VoiceTranscribeOut


class VoiceService:
    """Speech-to-text (Sarvam Saaras) and text-to-speech (Sarvam Bulbul) broker.

    When ``SARVAM_API_KEY`` is not configured (demo mode), returns explicit mock
    metadata and never pretends real transcription or audio synthesis occurred.
    """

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
                provider="mock",
                note="Empty audio received. Please repeat or type your question.",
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

        # Real Sarvam Saaras STT call should be verified with live credentials.
        return VoiceTranscribeOut(
            transcript="",
            language=language,
            confidence=0.0,
            needs_retry=True,
            provider="sarvam",
            note="Sarvam STT integration scaffold ready; live credential test pending.",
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
                spoken_text=spoken_text,
                language=language,
                provider="mock",
                note="Sarvam TTS is not configured in demo mode; client may use local TTS fallback.",
            )

        # Real Sarvam Bulbul TTS call should be verified with live credentials.
        return VoiceSynthesizeOut(
            audio_available=False,
            audio_url=None,
            spoken_text=spoken_text,
            language=language,
            provider="sarvam",
            note="Sarvam TTS integration scaffold ready; live credential test pending.",
        )
