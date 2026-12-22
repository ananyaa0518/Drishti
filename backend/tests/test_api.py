from fastapi.testclient import TestClient

from app.core.config import settings
from app.main import app

client = TestClient(app)


def test_health_starts_without_supabase():
    res = client.get("/api/health")
    assert res.status_code == 200
    body = res.json()
    assert body["status"] == "success"
    assert body["demo_mode"] is True
    assert "providers" in body


def test_subjects_and_lessons_all_four():
    res = client.get("/api/subjects")
    assert res.status_code == 200
    subjects = res.json()["subjects"]
    assert [s["name"] for s in subjects] == [
        "Science",
        "Mathematics",
        "Hindi",
        "English",
    ]

    # Check Water Cycle lesson detail (en-IN & hi-IN)
    wc = client.get("/api/lesson/les-water-cycle?language=en-IN")
    assert wc.status_code == 200
    lesson = wc.json()["lesson"]
    assert lesson["title"] == "Water Cycle"
    assert lesson["has_simulation"] is True
    assert len(lesson["sections"]) == 3
    assert "spoken_text" in lesson and "accessible_text" in lesson

    wc_hi = client.get("/api/lesson/les-water-cycle?language=hi-IN")
    assert wc_hi.status_code == 200
    assert wc_hi.json()["lesson"]["title"] == "जल चक्र"

    # Subject lesson list
    math_list = client.get("/api/lessons/sub-math")
    assert math_list.status_code == 200
    assert math_list.json()["lessons"][0]["title"] == "Understanding Fractions"

    # Unknown subject / lesson returns 404
    assert client.get("/api/lessons/unknown").status_code == 404
    assert client.get("/api/lesson/unknown").status_code == 404


def test_water_cycle_full_demo_journey(monkeypatch):
    # Ensure demo journey test never hits live APIs or consumes credits.
    monkeypatch.setattr(settings, "MISTRAL_API_KEY", None)
    monkeypatch.setattr(settings, "SARVAM_API_KEY", None)

    # 1. Start session (no login required)
    s_res = client.post(
        "/api/sessions",
        json={"lesson_id": "les-water-cycle", "learning_mode": "explore", "language": "en-IN"},
    )
    assert s_res.status_code == 201
    session_id = s_res.json()["session"]["id"]

    # 2. Check simulation initial state
    sim = client.get(f"/api/sessions/{session_id}/simulations/les-water-cycle")
    assert sim.status_code == 200
    assert sim.json()["simulation"]["current_stage"]["id"] == "heating"

    # 3. Wrong prediction -> feedback, then right prediction -> perform action -> step through all 5 stages
    wrong = client.post(
        f"/api/sessions/{session_id}/simulations/les-water-cycle/actions",
        json={"action": "predict", "prediction_id": "turn_ice"},
    )
    assert wrong.status_code == 200
    assert wrong.json()["result"]["is_correct_prediction"] is False

    for stage_id in ["heating", "evaporation", "cooling", "condensation", "precipitation"]:
        cur = client.get(f"/api/sessions/{session_id}/simulations/les-water-cycle")
        assert cur.json()["simulation"]["current_stage"]["id"] == stage_id
        act = client.post(
            f"/api/sessions/{session_id}/simulations/les-water-cycle/actions",
            json={"action": "perform_action"},
        )
        assert act.status_code == 200
        assert act.json()["result"]["outcome_title"] is not None
        nxt = client.post(
            f"/api/sessions/{session_id}/simulations/les-water-cycle/actions",
            json={"action": "next_stage"},
        )
        assert nxt.status_code == 200

    assert nxt.json()["result"]["state"]["completed"] is True

    # 4. Ask AI Tutor (mock fallback, explicit provider)
    sugg = client.get("/api/tutor/suggestions/les-water-cycle?language=en-IN")
    assert sugg.status_code == 200
    assert len(sugg.json()["suggestions"]) == 4

    tutor_res = client.post(
        f"/api/sessions/{session_id}/tutor/messages",
        json={"message_text": "Why does it rain?", "language": "en-IN"},
    )
    assert tutor_res.status_code == 201
    reply = tutor_res.json()["reply"]
    assert reply["matched"] is True
    assert reply["provider"] == "mock"
    assert "rain" in reply["accessible_text"].lower()

    hist = client.get(f"/api/sessions/{session_id}/tutor/messages")
    assert hist.status_code == 200
    assert len(hist.json()["history"]["messages"]) == 2

    # 5. Voice endpoints explicitly indicate mock mode (never fake STT/TTS)
    synth = client.post(
        "/api/voice/synthesize",
        json={"spoken_text": "Hello!", "language": "en-IN"},
    )
    assert synth.status_code == 200
    assert synth.json()["result"]["provider"] == "mock"
    assert synth.json()["result"]["audio_available"] is False

    stt = client.post(
        "/api/voice/transcribe",
        json={"audio_base64": "ZmFrZS13YXYtYnl0ZXM=", "filename": "sample.wav", "language": "en-IN"},
    )
    assert stt.status_code == 200
    assert stt.json()["result"]["provider"] == "mock"
    assert stt.json()["result"]["transcript"] == ""
    assert stt.json()["result"]["needs_retry"] is True

    # 6. Quiz flow: public quiz omits answers, retry earns 1 pt, skip earns 0 pts
    q_res = client.get("/api/lessons/les-water-cycle/quiz?language=en-IN")
    assert q_res.status_code == 200
    quiz = q_res.json()["quiz"]
    assert quiz["total_questions"] == 4
    assert "correct_answer" not in quiz["questions"][0]

    a_res = client.post(f"/api/sessions/{session_id}/quizzes/les-water-cycle/attempts?language=en-IN")
    assert a_res.status_code == 201
    attempt_id = a_res.json()["attempt"]["id"]

    # Q1 wrong -> retry -> correct (1 pt)
    w = client.post(
        f"/api/quiz-attempts/{attempt_id}/answers",
        json={"question_id": "q-wc-1", "selected_option": "It turns into stones"},
    )
    assert w.status_code == 200
    assert w.json()["feedback"]["can_retry"] is True
    assert w.json()["feedback"]["status"] == "incorrect_attempt"
    assert "evaporates into water vapour" not in w.json()["feedback"]["accessible_text"]

    r = client.post(
        f"/api/quiz-attempts/{attempt_id}/answers",
        json={"question_id": "q-wc-1", "selected_option": "It evaporates into water vapour"},
    )
    assert r.status_code == 200
    assert r.json()["feedback"]["is_correct"] is True

    # Q2 correct, Q3 skipped, Q4 correct
    client.post(
        f"/api/quiz-attempts/{attempt_id}/answers",
        json={"question_id": "q-wc-2", "selected_option": "Clouds"},
    )
    client.post(
        f"/api/quiz-attempts/{attempt_id}/answers",
        json={"question_id": "q-wc-3", "skip": True},
    )
    client.post(
        f"/api/quiz-attempts/{attempt_id}/answers",
        json={"question_id": "q-wc-4", "selected_option": "In rivers, ponds, and puddles"},
    )

    comp = client.post(f"/api/quiz-attempts/{attempt_id}/complete")
    assert comp.status_code == 200
    assert comp.json()["attempt"]["score"] == 3
    assert comp.json()["attempt"]["skipped_count"] == 1
    assert comp.json()["progress"]["completed"] is True
    assert comp.json()["progress"]["progress_percentage"] == 1.0

    # 7. Progress summary reflects completed lesson & separate quiz result
    prog = client.get("/api/progress")
    assert prog.status_code == 200
    p = prog.json()["progress"]
    assert p["lessons_started"] >= 1
    assert p["lessons_completed"] >= 1
    assert len(p["quiz_results"]) >= 1


def test_deferred_auth_returns_503_when_supabase_unconfigured():
    res = client.get("/api/auth/me", headers={"Authorization": "Bearer fake-token"})
    assert res.status_code == 503
