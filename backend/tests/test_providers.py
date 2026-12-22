import base64
from unittest.mock import patch

import httpx
import pytest
from fastapi.testclient import TestClient

from app.core.config import settings
from app.main import app

client = TestClient(app)


class _DummyResponse:
    def __init__(self, status_code: int, json_body=None):
        self.status_code = status_code
        self._json = json_body or {}

    def json(self):
        return self._json


def _create_water_cycle_session() -> str:
    res = client.post(
        "/api/sessions",
        json={"lesson_id": "les-water-cycle", "learning_mode": "explore", "language": "en-IN"},
    )
    assert res.status_code == 201
    return res.json()["session"]["id"]


def test_mistral_unconfigured_uses_mock_fallback(monkeypatch):
    monkeypatch.setattr(settings, "MISTRAL_API_KEY", None)
    sid = _create_water_cycle_session()
    res = client.post(
        f"/api/sessions/{sid}/tutor/messages",
        json={"message_text": "Why does it rain?", "language": "en-IN"},
    )
    assert res.status_code == 201
    assert res.json()["reply"]["provider"] == "mock"


def test_mistral_configured_sends_lesson_context_and_returns_live_provider(monkeypatch):
    monkeypatch.setattr(settings, "MISTRAL_API_KEY", "test-mistral-secret")
    monkeypatch.setattr(settings, "MISTRAL_MODEL", "mistral-small-latest")
    sid = _create_water_cycle_session()

    captured = {}

    def fake_post(url, headers=None, json=None, timeout=None):
        captured["url"] = url
        captured["headers"] = headers
        captured["json"] = json
        return _DummyResponse(
            200,
            {"choices": [{"message": {"content": "Tiny drops join and fall as rain!"}}]},
        )

    with patch("app.services.tutor_service.httpx.post", side_effect=fake_post):
        res = client.post(
            f"/api/sessions/{sid}/tutor/messages",
            json={"message_text": "Why does it rain?", "language": "en-IN"},
        )

    assert res.status_code == 201
    reply = res.json()["reply"]
    assert reply["provider"] == "mistral"
    assert reply["accessible_text"] == "Tiny drops join and fall as rain!"
    assert "Water Cycle" in captured["json"]["messages"][0]["content"]
    assert captured["json"]["model"] == "mistral-small-latest"
    assert "test-mistral-secret" not in res.text


def test_mistral_errors_return_proper_http_codes(monkeypatch):
    monkeypatch.setattr(settings, "MISTRAL_API_KEY", "bad-key")
    sid = _create_water_cycle_session()

    with patch("app.services.tutor_service.httpx.post", return_value=_DummyResponse(401)):
        res = client.post(
            f"/api/sessions/{sid}/tutor/messages",
            json={"message_text": "Hello", "language": "en-IN"},
        )
        assert res.status_code == 401
        assert "bad-key" not in res.text

    with patch("app.services.tutor_service.httpx.post", return_value=_DummyResponse(429)):
        res = client.post(
            f"/api/sessions/{sid}/tutor/messages",
            json={"message_text": "Hello", "language": "en-IN"},
        )
        assert res.status_code == 429

    with patch("app.services.tutor_service.httpx.post", side_effect=httpx.TimeoutException("timeout")):
        res = client.post(
            f"/api/sessions/{sid}/tutor/messages",
            json={"message_text": "Hello", "language": "en-IN"},
        )
        assert res.status_code == 504


def test_sarvam_stt_configured_uses_official_header_and_model(monkeypatch):
    monkeypatch.setattr(settings, "SARVAM_API_KEY", "test-sarvam-key")
    captured = {}

    def fake_post(url, headers=None, files=None, data=None, timeout=None):
        captured["url"] = url
        captured["headers"] = headers
        captured["data"] = data
        return _DummyResponse(200, {"transcript": "बादल कैसे बनते हैं", "language_code": "hi-IN"})

    wav_b64 = base64.b64encode(b"RIFFmockwav").decode()
    with patch("app.services.voice_service.httpx.post", side_effect=fake_post):
        res = client.post(
            "/api/voice/transcribe",
            json={"audio_base64": wav_b64, "filename": "q.wav", "language": "hi-IN"},
        )

    assert res.status_code == 200
    body = res.json()["result"]
    assert body["provider"] == "sarvam"
    assert body["transcript"] == "बादल कैसे बनते हैं"
    assert body["language"] == "hi-IN"
    assert body["needs_retry"] is False
    assert captured["url"] == "https://api.sarvam.ai/speech-to-text"
    assert captured["headers"]["api-subscription-key"] == "test-sarvam-key"
    assert captured["data"]["model"] == "saaras:v4"
    assert "test-sarvam-key" not in res.text


def test_sarvam_stt_rejects_unsupported_format(monkeypatch):
    monkeypatch.setattr(settings, "SARVAM_API_KEY", "test-sarvam-key")
    b64 = base64.b64encode(b"text").decode()
    res = client.post(
        "/api/voice/transcribe",
        json={"audio_base64": b64, "filename": "notes.txt", "language": "en-IN"},
    )
    assert res.status_code == 400


def test_sarvam_tts_configured_decodes_base64_audio(monkeypatch):
    monkeypatch.setattr(settings, "SARVAM_API_KEY", "test-sarvam-key")
    raw_wav = b"RIFF0000WAVEfmt "
    expected_b64 = base64.b64encode(raw_wav).decode()
    captured = {}

    def fake_post(url, headers=None, json=None, timeout=None):
        captured["url"] = url
        captured["headers"] = headers
        captured["json"] = json
        return _DummyResponse(200, {"audios": [expected_b64]})

    with patch("app.services.voice_service.httpx.post", side_effect=fake_post):
        res = client.post(
            "/api/voice/synthesize",
            json={"spoken_text": "Hello learner!", "language": "en-IN", "speech_speed": 0.9},
        )

    assert res.status_code == 200
    body = res.json()["result"]
    assert body["provider"] == "sarvam"
    assert body["audio_available"] is True
    assert body["audio_base64"] == expected_b64
    assert body["content_type"] == "audio/wav"
    assert body["audio_bytes_length"] == len(raw_wav)
    assert captured["url"] == "https://api.sarvam.ai/text-to-speech"
    assert captured["headers"]["api-subscription-key"] == "test-sarvam-key"
    assert captured["json"]["model"] == "bulbul:v4-flash"
    assert captured["json"]["language_code"] == "en-IN"
    assert "test-sarvam-key" not in res.text


def test_sarvam_unconfigured_uses_mock_metadata(monkeypatch):
    monkeypatch.setattr(settings, "SARVAM_API_KEY", None)
    tts = client.post(
        "/api/voice/synthesize",
        json={"spoken_text": "Hello!", "language": "en-IN"},
    )
    assert tts.status_code == 200
    assert tts.json()["result"]["provider"] == "mock"
    assert tts.json()["result"]["audio_available"] is False
