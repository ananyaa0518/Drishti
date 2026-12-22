import base64

from fastapi import APIRouter, HTTPException

from app.schemas.demo import VoiceSynthesizeIn, VoiceTranscribeIn
from app.services.tutor_service import ProviderError
from app.services.voice_service import VoiceService

router = APIRouter()
_voice_service = VoiceService()


@router.post("/voice/transcribe")
def transcribe_voice(payload: VoiceTranscribeIn):
    audio_bytes = b""
    if payload.audio_base64:
        try:
            audio_bytes = base64.b64decode(payload.audio_base64)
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
        raise HTTPException(status_code=exc.status_code, detail=exc.message)
    return {"status": "success", "result": result.model_dump()}


@router.post("/voice/synthesize")
def synthesize_voice(payload: VoiceSynthesizeIn):
    try:
        result = _voice_service.synthesize(
            spoken_text=payload.spoken_text,
            language=payload.language,
            speech_speed=payload.speech_speed,
        )
    except ProviderError as exc:
        raise HTTPException(status_code=exc.status_code, detail=exc.message)
    return {"status": "success", "result": result.model_dump()}
