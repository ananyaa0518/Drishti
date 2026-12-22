
import base64

from fastapi import APIRouter, HTTPException

from app.repositories.mock_repositories import curriculum_repo, session_repo
from app.schemas.demo import VoiceAskIn, VoiceSynthesizeIn, VoiceTranscribeIn
from app.services.tutor_service import ProviderError, TutorService
from app.services.voice_service import VoiceService

router = APIRouter()

_voice_service = VoiceService()
_tutor_service = TutorService(curriculum_repo, session_repo)


@router.post("/voice/transcribe")
def transcribe_voice(payload: VoiceTranscribeIn):
    audio_bytes = b""

    if payload.audio_base64:
        try:
            audio_bytes = base64.b64decode(
                payload.audio_base64,
                validate=True,
            )
        except Exception:
            raise HTTPException(
                status_code=400,
                detail="Invalid base64 audio payload.",
            )

    try:
        result = _voice_service.transcribe(
            audio_bytes=audio_bytes,
            language=payload.language,
            filename=payload.filename,
        )
    except ProviderError as exc:
        raise HTTPException(
            status_code=exc.status_code,
            detail=exc.message,
        )

    return {
        "status": "success",
        "result": result.model_dump(),
    }


@router.post("/voice/synthesize")
def synthesize_voice(payload: VoiceSynthesizeIn):
    try:
        result = _voice_service.synthesize(
            spoken_text=payload.spoken_text,
            language=payload.language,
            speech_speed=payload.speech_speed,
        )
    except ProviderError as exc:
        raise HTTPException(
            status_code=exc.status_code,
            detail=exc.message,
        )

    return {
        "status": "success",
        "result": result.model_dump(),
    }


@router.post("/voice/ask")
def ask_with_voice(payload: VoiceAskIn):
    # 1. Validate the session before calling external services.
    session = session_repo.get_session(payload.session_id)

    if session is None:
        raise HTTPException(
            status_code=404,
            detail="Session not found.",
        )

    # 2. Decode the recorded audio.
    if not payload.audio_base64:
        raise HTTPException(
            status_code=400,
            detail="Audio is required.",
        )

    try:
        audio_bytes = base64.b64decode(
            payload.audio_base64,
            validate=True,
        )
    except Exception:
        raise HTTPException(
            status_code=400,
            detail="Invalid base64 audio payload.",
        )

    if not audio_bytes:
        raise HTTPException(
            status_code=400,
            detail="Audio is empty.",
        )

    # 3. Speech-to-text using Gnani.
    try:
        transcript = _voice_service.transcribe(
            audio_bytes=audio_bytes,
            language=payload.language,
            filename=payload.filename,
        )
    except ProviderError as exc:
        raise HTTPException(
            status_code=exc.status_code,
            detail=exc.message,
        )

    # 4. If speech was unclear, ask the child to try again.
    if transcript.needs_retry or not transcript.transcript.strip():
        return {
            "status": "success",
            "transcript": transcript.model_dump(),
            "reply": None,
            "audio": None,
            "needs_retry": True,
        }

    # 5. Send the recognized question to the Mistral tutor.
    try:
        reply = _tutor_service.ask(
            session_id=payload.session_id,
            lesson_id=session["lesson_id"],
            question=transcript.transcript,
            language=transcript.language,
        )
    except ProviderError as exc:
        raise HTTPException(
            status_code=exc.status_code,
            detail=exc.message,
        )

    # 6. Convert the tutor's answer into speech using Gnani TTS.
    try:
        audio = _voice_service.synthesize(
            spoken_text=reply.spoken_text,
            language=reply.language,
            speech_speed=1.0,
        )
    except ProviderError as exc:
        raise HTTPException(
            status_code=exc.status_code,
            detail=exc.message,
        )

    # 7. Return the complete voice interaction.
    return {
        "status": "success",
        "transcript": transcript.model_dump(),
        "reply": reply.model_dump(mode="json"),
        "audio": audio.model_dump(),
        "needs_retry": False,
    }
