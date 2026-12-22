import base64
from pathlib import Path
from typing import Optional

import requests
from gnani.stt.client import _build_rest_form
from gnani.stt import GnaniSTTClient
from gnani.stt.exceptions import (
    APIError as GnaniSTTAPIError,
    AuthenticationError as GnaniSTTAuthenticationError,
    InvalidAudioError,
)
from gnani.tts import AudioConfig, GnaniTTSClient
from gnani.tts.exceptions import (
    APIError as GnaniTTSAPIError,
    AuthenticationError as GnaniTTSAuthenticationError,
)

from app.core.config import settings
from app.schemas.demo import (
    LanguageCode,
    VoiceSynthesizeOut,
    VoiceTranscribeOut,
)
from app.services.tutor_service import ProviderError


# Supported audio formats for Gnani STT.
_SUPPORTED_AUDIO_EXTENSIONS = {
    ".wav",
    ".mp3",
    ".flac",
    ".ogg",
    ".m4a",
}

_CONTENT_TYPE_BY_EXT = {
    ".wav": "audio/wav",
    ".mp3": "audio/mpeg",
    ".flac": "audio/flac",
    ".ogg": "audio/ogg",
    ".m4a": "audio/mp4",
    ".aac": "audio/aac",
}

# Gnani Timbre v3.0 configuration.
_GNANI_TTS_MODEL = "timbre-v3.0"
_GNANI_TTS_VOICE = "Shivani"

_GNANI_AUDIO_CONFIG = AudioConfig(
    sample_rate=48000,
    encoding="linear_pcm",
    num_channels=1,
    sample_width=2,
    container="wav",
)


class VoiceService:
    """Gnani Prisma STT and Timbre TTS integration."""

    def __init__(self) -> None:
        self._stt_client = None
        self._tts_client = None

        if settings.gnani_configured:
            self._stt_client = GnaniSTTClient(
                api_key=settings.GNANI_API_KEY
            )
            self._tts_client = GnaniTTSClient(
                api_key=settings.GNANI_API_KEY
            )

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
                confidence=None,
                needs_retry=True,
                provider="mock" if not settings.gnani_configured else "gnani",
                note="Empty audio received. Please repeat your question.",
            )

        safe_name = Path(filename or "audio.wav").name
        ext = Path(safe_name).suffix.lower() or ".wav"

        if ext not in _SUPPORTED_AUDIO_EXTENSIONS:
            raise ProviderError(
                f"Unsupported audio format '{ext}'. "
                "Use WAV, MP3, FLAC, OGG, or M4A.",
                status_code=400,
                code="UNSUPPORTED_AUDIO_FORMAT",
            )

        if not settings.gnani_configured or self._stt_client is None:
            return VoiceTranscribeOut(
                transcript="",
                language=language,
                confidence=None,
                needs_retry=True,
                provider="mock",
                note=(
                    "Gnani STT is not configured. "
                    "No real transcription was performed."
                ),
            )

        try:
            form_data = _build_rest_form(
                language,
                model="prisma-v3.0",
                format="transcribe",
                itn_native_numerals=False,
                language_candidates=None,
                keywords=None,
                topic=None,
                previous_text=None,
                speaker_names=None,
)

            mime_type = _CONTENT_TYPE_BY_EXT.get(ext)

            if mime_type is None:
                raise ProviderError(
                    "Unsupported audio format.",
                    status_code=400,
                    code="UNSUPPORTED_AUDIO_FORMAT",
    )

            response = requests.post(
                f"{self._stt_client.base_url}/stt/v3",
                headers=self._stt_client._build_headers(),
                files={
                    "audio_file": (
                        safe_name,
                        audio_bytes,
                        mime_type,
        )
    },
                data=form_data,
                timeout=self._stt_client.timeout,
)

            if response.status_code != 200:
                raise GnaniSTTAPIError(
                    response.status_code,
                    response.text,
    )

            data = response.json()

        except GnaniSTTAuthenticationError:
            raise ProviderError(
                "Gnani credentials were rejected.",
                status_code=401,
                code="GNANI_AUTH_ERROR",
            )

        except InvalidAudioError:
            raise ProviderError(
                "Gnani could not recognize the supplied audio format or content.",
                status_code=400,
                code="GNANI_INVALID_AUDIO",
            )

        except GnaniSTTAPIError as exc:
            print(
                "GNANI STT DEBUG:",
                {   
                    "status_code": exc.status_code,
                    "error_code": getattr(exc, "error_code", None),
                    "body": str(exc.body)[:1500],
                    },
    )
            if exc.status_code in {401, 403}:
                raise ProviderError(
                    "Gnani credentials were rejected.",
                    status_code=401,
                    code="GNANI_AUTH_ERROR",
                )

            if exc.status_code == 429:
                raise ProviderError(
                    "Gnani STT rate limit reached. Please retry shortly.",
                    status_code=429,
                    code="GNANI_RATE_LIMITED",
                )

            raise ProviderError(
                f"Gnani STT returned an API error.",
                status_code=502,
                code="GNANI_STT_API_ERROR",
            )

        except requests.Timeout:
            raise ProviderError(
                f"Gnani STT request timed out.",
                status_code=504,
                code="GNANI_STT_TIMEOUT",
            )

        except requests.RequestException:
            raise ProviderError(
                "Could not connect to the Gnani STT service.",
                status_code=502,
                code="GNANI_STT_CONNECTION_ERROR",
            )

        except Exception:
            raise ProviderError(
                "Gnani STT could not process the audio.",
                status_code=502,
                code="GNANI_STT_ERROR",
            )

        if not isinstance(data, dict):
            raise ProviderError(
                "Gnani STT returned an unexpected response.",
                status_code=502,
                code="GNANI_STT_INVALID_RESPONSE",
            )

        if data.get("success") is False:
            raise ProviderError(
                "Gnani STT reported an unsuccessful transcription.",
                status_code=502,
                code="GNANI_STT_UNSUCCESSFUL",
            )

        transcript = str(data.get("transcript") or "").strip()

        detected_language = (
            data.get("detected_language_code") or language
        )

        if detected_language not in {"en-IN", "hi-IN"}:
            detected_language = language

        return VoiceTranscribeOut(
            transcript=transcript,
            language=detected_language,
            confidence=None,
            needs_retry=not bool(transcript),
            provider="gnani",
            note=(
                None
                if transcript
                else "No clear speech detected. Please try again."
            ),
        )

    def synthesize(
        self,
        spoken_text: str,
        language: LanguageCode = "en-IN",
        speech_speed: float = 1.0,
    ) -> VoiceSynthesizeOut:

        if not settings.gnani_configured or self._tts_client is None:
            return VoiceSynthesizeOut(
                audio_available=False,
                audio_url=None,
                audio_base64=None,
                content_type=None,
                audio_bytes_length=0,
                spoken_text=spoken_text,
                language=language,
                provider="mock",
                note=(
                    "Gnani TTS is not configured. "
                    "No audio was generated."
                ),
            )

        speed = max(0.8, min(float(speech_speed), 1.2))

        try:
            audio_bytes = self._tts_client.synthesize(
                text=spoken_text,
                voice=_GNANI_TTS_VOICE,
                model=_GNANI_TTS_MODEL,
                language=language,
                speed=speed,
                audio_config=_GNANI_AUDIO_CONFIG,
            )

        except GnaniTTSAuthenticationError:
            raise ProviderError(
                "Gnani credentials were rejected.",
                status_code=401,
                code="GNANI_AUTH_ERROR",
            )

        except GnaniTTSAPIError as exc:
            if exc.status_code in {401, 403}:
                raise ProviderError(
                    "Gnani credentials were rejected.",
                    status_code=401,
                    code="GNANI_AUTH_ERROR",
                )

            if exc.status_code == 429:
                raise ProviderError(
                    "Gnani TTS rate limit reached. Please retry shortly.",
                    status_code=429,
                    code="GNANI_RATE_LIMITED",
                )

            raise ProviderError(
                "Gnani TTS returned an API error.",
                status_code=502,
                code="GNANI_TTS_API_ERROR",
            )

        except requests.Timeout:
            raise ProviderError(
                "Gnani TTS request timed out.",
                status_code=504,
                code="GNANI_TTS_TIMEOUT",
            )

        except requests.RequestException:
            raise ProviderError(
                "Could not connect to the Gnani TTS service.",
                status_code=502,
                code="GNANI_TTS_CONNECTION_ERROR",
            )

        except Exception:
            raise ProviderError(
                "Gnani TTS could not generate the audio.",
                status_code=502,
                code="GNANI_TTS_ERROR",
            )

        if not isinstance(audio_bytes, bytes) or not audio_bytes:
            raise ProviderError(
                "Gnani TTS returned empty or invalid audio.",
                status_code=502,
                code="GNANI_TTS_INVALID_AUDIO",
            )

        audio_base64 = base64.b64encode(audio_bytes).decode("ascii")

        return VoiceSynthesizeOut(
            audio_available=True,
            audio_url=None,
            audio_base64=audio_base64,
            content_type="audio/wav",
            audio_bytes_length=len(audio_bytes),
            spoken_text=spoken_text,
            language=language,
            provider="gnani",
            note=None,
        )