# Drishti API Contracts

**Version:** 1.1.0  
**Status:** Revised implementation baseline  
**Base path:** `/api/v1`  
**Backend:** FastAPI modular monolith  
**Database:** Supabase PostgreSQL  
**Audience:** Flutter and FastAPI developers

---

## 1. Purpose and scope

Drishti is a voice-first, accessible experiential-learning application for blind children aged 6–10. The initial curriculum supports Hindi and English and includes Mathematics, Science, Hindi and English.

This contract defines communication between the Flutter application and FastAPI. It covers:

- Parent/educator authentication and child-profile ownership.
- Curriculum discovery and lesson content.
- Learning sessions, checkpoints and deterministic simulations.
- AI tutor messages and voice processing.
- Curated quizzes, retries and progress reporting.

The contract is a proposed v1 baseline. Existing database tables and routes must be reconciled before migration; do not silently rename or drop existing fields.

### Core rules

1. **The backend is the only service that calls external AI providers.** Sarvam and Mistral credentials must never be shipped in the Flutter app.
2. **Learning outcomes are deterministic.** Python simulation logic and quiz validators determine correctness and state transitions. The LLM may explain a validated outcome but cannot change it.
3. **Curriculum-grounded tutoring.** Retrieve approved lesson material where available. If retrieval is unavailable, the tutor must say when it does not know rather than inventing curriculum facts.
4. **Accessible responses.** Child-facing responses provide `spoken_text` and `accessible_text`. They must convey the same meaning.
5. **Progress and assessment are separate.** Activity checkpoints track lesson engagement; quiz attempts track assessment outcomes.
6. **Privacy by default.** Store minimal child information. Do not retain raw audio by default.
7. **Accessibility is not dependent on audio alone.** Flutter controls must expose semantics and support OS screen readers. Braille support depends on device/OS compatibility and must be tested with actual supported hardware.

---

## 2. Architecture and request flow

### 2.1 Main request paths

**Curriculum**
`Flutter → FastAPI → PostgreSQL → Flutter`

**Voice question**
`Flutter records audio → POST /voice/transcribe → transcript → POST /sessions/{id}/tutor/messages → validated tutor response → optional TTS → Flutter playback`

**Voice simulation action**
`Flutter records audio → POST /voice/transcribe → transcript/action mapping → POST /simulations/{activity_id}/actions → deterministic state machine → narration/TTS → Flutter`

The transcript endpoint does not itself execute a tutor request or simulation action. The client sends the returned transcript to the appropriate endpoint, or a future backend orchestration endpoint may combine these operations.

**Tutor**
`Flutter text/transcript → Tutor Coordinator → optional curriculum retrieval → Mistral → child-safety/content validator → optional Bulbul TTS → Flutter`

**Simulation**
`Flutter action → action allowlist + deterministic Python state machine → persisted state → optional narration/TTS`

**Quiz**
`Flutter answer/transcript → deterministic answer evaluator → response + feedback + retry decision → persisted response`

### 2.2 Trust boundaries

- Flutter is an untrusted client. Never trust a supplied `child_id`, `session_id`, `attempt_id`, action, score or ownership claim without server-side validation.
- Supabase Auth authenticates the parent/educator account. FastAPI verifies the JWT signature, issuer, audience and expiry.
- Every child/session/attempt lookup must enforce ownership on the server.
- External provider responses are untrusted until validated.
- Never return database secrets, provider keys, stack traces or internal prompts.

---

## 3. API conventions

| Convention | Standard |
|---|---|
| Base URL | `https://<host>/api/v1` |
| Local URL | `http://127.0.0.1:8000/api/v1` |
| Transport | HTTPS in production |
| JSON | `application/json; charset=utf-8` |
| Audio upload | `multipart/form-data` |
| IDs | UUID strings |
| Timestamps | ISO 8601 UTC |
| JSON naming | `snake_case` |
| Languages | `en-IN`, `hi-IN` |
| Learning modes | `listen`, `explore`, `read_touch` |
| Session status | `active`, `paused`, `completed`, `abandoned` |
| Completion status | `not_started`, `in_progress`, `completed` |

### 3.1 Headers

Authenticated endpoints require:

```http
Authorization: Bearer <supabase_access_token>
Accept: application/json
Accept-Language: en-IN
X-Request-ID: optional-client-correlation-id
```

`Content-Type` is required when a request has a body. Do not manually set the multipart boundary for audio uploads; let the HTTP client set it.

### 3.2 Success envelope

```json
{
  "status": "success",
  "data": {},
  "request_id": "req_example"
}
```

### 3.3 Error envelope

```json
{
  "status": "error",
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "The request could not be processed.",
    "details": {}
  },
  "request_id": "req_example"
}
```

Do not expose raw exception messages or stack traces in production.

### 3.4 Pagination

List endpoints should use cursor pagination when the result set may grow:

`?limit=20&cursor=<opaque-cursor>`

Responses include `next_cursor`, which is `null` when no more results exist. Enforce a maximum limit of 100. Small fixed catalogues may initially return all rows, but the response shape should remain easy to paginate later.

### 3.5 Idempotency and retries

For operations that create durable records or trigger provider costs, accept an optional `Idempotency-Key` header. The server should return the original result for a repeated key from the same authenticated user and endpoint within the retention window. The Flutter client should not blindly retry a request that may have succeeded; use an idempotency key for safe retries.

---

## 4. Authentication, ownership and child privacy

### 4.1 Authentication model

- A parent/educator signs in using Supabase Auth.
- Flutter obtains the Supabase access token and sends it as a bearer token.
- FastAPI verifies the token and extracts the authenticated Supabase user UUID (`auth_user_id`).
- Child profiles belong to that authenticated account through `ChildProfile.owner_user_id`.
- All child-scoped requests verify that `ChildProfile.owner_user_id` equals the authenticated user ID.
- A child profile is not an authentication account. Children do not need their own email/password account for v1.

### 4.2 Required ownership relationship

Add or confirm this relationship in the database:

```sql
-- Illustrative migration; review existing schema and constraints first.
ALTER TABLE child_profiles
ADD COLUMN owner_user_id UUID REFERENCES auth.users(id);

CREATE INDEX IF NOT EXISTS idx_child_profiles_owner_user_id
ON child_profiles(owner_user_id);
```

If the current table uses a different name, adapt the migration rather than creating a duplicate table. Existing rows must be safely backfilled or handled before making the column `NOT NULL`.

Enable Row Level Security on child-owned tables. Policies should restrict access to rows reachable through a child whose `owner_user_id = auth.uid()`. FastAPI must still enforce authorization. If a Supabase service-role key is used by the backend, it bypasses RLS; therefore application-level ownership checks are mandatory.

### 4.3 Child data minimization

Store only what the learning experience needs:

- `display_name` (nickname preferred; not necessarily legal name)
- `age`
- `class_level`
- `preferred_language`
- accessibility preferences
- learning progress and quiz outcomes

Do not request a child's phone number, home address, personal email or unnecessary identifying information.

For real-world testing with children, obtain appropriate parent/guardian consent and follow applicable child-data requirements. This API contract does not itself establish legal compliance.

---

## 5. Endpoint index

All paths below are relative to `/api/v1`.

| Module | Method | Endpoint | Purpose |
|---|---|---|---|
| System | GET | `/health` | Health check |
| Profiles | POST | `/children` | Create child profile |
| Profiles | GET | `/children` | List owned profiles |
| Profiles | GET | `/children/{child_id}` | Get profile |
| Profiles | PATCH | `/children/{child_id}` | Update profile |
| Accessibility | GET | `/children/{child_id}/accessibility` | Get preferences |
| Accessibility | PUT | `/children/{child_id}/accessibility` | Replace preferences |
| Curriculum | GET | `/subjects` | List subjects |
| Curriculum | GET | `/subjects/{subject_id}/lessons` | List lessons |
| Curriculum | GET | `/lessons/{lesson_id}` | Get lesson and activities |
| Curriculum | GET | `/lessons/{lesson_id}/activities/{activity_id}` | Get activity content |
| Sessions | POST | `/sessions` | Start session |
| Sessions | GET | `/sessions/{session_id}` | Resume session |
| Sessions | PATCH | `/sessions/{session_id}` | Pause/complete/switch activity |
| Sessions | POST | `/sessions/{session_id}/checkpoints` | Save checkpoint |
| Simulations | GET | `/sessions/{session_id}/simulations/{activity_id}` | Get simulation state |
| Simulations | POST | `/sessions/{session_id}/simulations/{activity_id}/actions` | Execute allowed action |
| Tutor | POST | `/sessions/{session_id}/tutor/messages` | Send tutor message |
| Tutor | GET | `/sessions/{session_id}/tutor/messages` | Get tutor history |
| Voice | POST | `/voice/transcribe` | Speech-to-text |
| Voice | POST | `/voice/synthesize` | Text-to-speech |
| Quizzes | GET | `/lessons/{lesson_id}/quiz` | Get curated quiz |
| Quizzes | POST | `/sessions/{session_id}/quizzes/{quiz_id}/attempts` | Start attempt |
| Quizzes | POST | `/quiz-attempts/{attempt_id}/responses` | Submit answer |
| Quizzes | POST | `/quiz-attempts/{attempt_id}/complete` | Finalize attempt |
| Progress | GET | `/children/{child_id}/progress` | Get progress |

---

## 6. System

### 6.1 Health check

`GET /health`  
Authentication: none.

Response `200`:

```json
{
  "status": "success",
  "data": {
    "service": "drishti-api",
    "version": "1.1.0",
    "status": "healthy"
  },
  "request_id": "req_health"
}
```

This endpoint should report application health only. A separate readiness check may verify database connectivity without exposing credentials or infrastructure details.

---

## 7. Child profiles and accessibility

### 7.1 Create child profile

`POST /children`  
Authentication: required. Owner is derived from the verified JWT; never accept `owner_user_id` from the client.

Request:

```json
{
  "display_name": "Aarav",
  "age": 9,
  "class_level": "Class 4",
  "preferred_language": "hi-IN"
}
```

Validation:
- `display_name`: trimmed, 1–40 characters.
- `age`: integer from 6 through 10 for the initial target cohort.
- `class_level`: allowlisted values `Class 1` through `Class 5`.
- `preferred_language`: `en-IN` or `hi-IN`.

Response `201`:

```json
{
  "status": "success",
  "data": {
    "id": "11111111-1111-4111-8111-111111111111",
    "display_name": "Aarav",
    "age": 9,
    "class_level": "Class 4",
    "preferred_language": "hi-IN",
    "created_at": "2026-12-20T12:00:00Z",
    "accessibility": {
      "braille_enabled": false,
      "braille_input_preference": "none",
      "refreshable_display_preferred": false,
      "speech_speed": 1.0,
      "audio_enabled": true
    }
  },
  "request_id": "req_child_create"
}
```

Create default accessibility preferences in the same database transaction.

### 7.2 List child profiles

`GET /children`

Returns only profiles owned by the authenticated parent/educator.

Response `200`:

```json
{
  "status": "success",
  "data": {
    "children": [
      {
        "id": "11111111-1111-4111-8111-111111111111",
        "display_name": "Aarav",
        "age": 9,
        "class_level": "Class 4",
        "preferred_language": "hi-IN"
      }
    ],
    "next_cursor": null
  },
  "request_id": "req_children_list"
}
```

### 7.3 Get child profile

`GET /children/{child_id}`

Returns the profile and accessibility preferences. Return `404 CHILD_NOT_FOUND` for an unknown ID. To avoid leaking whether another account owns a child ID, use the same not-found response for records the caller is not authorized to access.

### 7.4 Update child profile

`PATCH /children/{child_id}`

At least one supported field is required. Example:

```json
{
  "preferred_language": "en-IN"
}
```

Only update supplied fields. Never allow the client to update ownership or database-managed timestamps.

### 7.5 Get accessibility preferences

`GET /children/{child_id}/accessibility`

Response:

```json
{
  "status": "success",
  "data": {
    "child_id": "11111111-1111-4111-8111-111111111111",
    "braille_enabled": true,
    "braille_input_preference": "on_screen_braille",
    "refreshable_display_preferred": false,
    "speech_speed": 0.9,
    "audio_enabled": true
  },
  "request_id": "req_accessibility_get"
}
```

### 7.6 Replace accessibility preferences

`PUT /children/{child_id}/accessibility`

Request:

```json
{
  "braille_enabled": true,
  "braille_input_preference": "on_screen_braille",
  "refreshable_display_preferred": false,
  "speech_speed": 0.9,
  "audio_enabled": true
}
```

Rules:
- `braille_enabled`: boolean.
- `braille_input_preference`: `none`, `on_screen_braille`, or `hardware_keyboard`.
- `refreshable_display_preferred`: boolean. This records a preference, not proof that a display is connected.
- `speech_speed`: number from 0.5 to 1.5.
- `audio_enabled`: boolean.

TalkBack/VoiceOver activation is controlled by the operating system. The app may explain how to enable these services but must not claim to toggle them itself. Braille compatibility must be tested on supported OS versions and devices.

---

## 8. Curriculum

### 8.1 List subjects

`GET /subjects?language=hi-IN`

Response:

```json
{
  "status": "success",
  "data": {
    "subjects": [
      {
        "id": "33333333-3333-4333-8333-333333333332",
        "name": "Science",
        "description": "Explore nature and everyday science.",
        "spoken_text": "Science. Explore nature and everyday science.",
        "accessible_text": "Science: Explore nature and everyday science."
      }
    ]
  },
  "request_id": "req_subjects"
}
```

### 8.2 List lessons by subject

`GET /subjects/{subject_id}/lessons?language=en-IN&class_level=Class%204`

Response:

```json
{
  "status": "success",
  "data": {
    "subject_id": "33333333-3333-4333-8333-333333333332",
    "language": "en-IN",
    "lessons": [
      {
        "id": "44444444-4444-4444-8444-444444444441",
        "subject_id": "33333333-3333-4333-8333-333333333332",
        "title": "Water Cycle",
        "description": "Explore evaporation, condensation and rainfall.",
        "class_level": "Class 4",
        "spoken_text": "Water Cycle. Explore how water moves through nature.",
        "accessible_text": "Water Cycle, Class 4. Explore evaporation, condensation and rainfall."
      }
    ],
    "next_cursor": null
  },
  "request_id": "req_lessons"
}
```

### 8.3 Get lesson detail

`GET /lessons/{lesson_id}?language=en-IN`

Response:

```json
{
  "status": "success",
  "data": {
    "id": "44444444-4444-4444-8444-444444444441",
    "subject_id": "33333333-3333-4333-8333-333333333332",
    "title": "Water Cycle",
    "class_level": "Class 4",
    "language": "en-IN",
    "intro": {
      "spoken_text": "Today we will follow a drop of water on its journey.",
      "accessible_text": "Introduction: Follow a drop of water through the water cycle.",
      "earcon_key": "lesson_start"
    },
    "tactile_prep": {
      "optional": true,
      "materials": [
        {
          "name": "small bowl",
          "spoken_text": "A small bowl may help with the optional activity.",
          "accessible_text": "Optional material: a small bowl. Use only with adult supervision."
        }
      ],
      "safety_note": "Any warm water activity requires adult supervision. The child must never handle boiling water."
    },
    "activities": [
      {
        "id": "55555555-5555-4555-8555-555555555551",
        "activity_name": "Story of a Raindrop",
        "learning_mode": "listen",
        "activity_type": "guided_audio"
      },
      {
        "id": "55555555-5555-4555-8555-555555555552",
        "activity_name": "Explore the Water Cycle",
        "learning_mode": "explore",
        "activity_type": "simulation"
      },
      {
        "id": "55555555-5555-4555-8555-555555555553",
        "activity_name": "Read and Touch",
        "learning_mode": "read_touch",
        "activity_type": "accessible_content"
      }
    ]
  },
  "request_id": "req_lesson_detail"
}
```

Do not make tactile materials mandatory. Every activity must remain usable if no physical materials are available.

### 8.4 Get activity content

`GET /lessons/{lesson_id}/activities/{activity_id}?language=en-IN`

The server must verify that the activity belongs to the requested lesson.

Response example:

```json
{
  "status": "success",
  "data": {
    "id": "55555555-5555-4555-8555-555555555551",
    "lesson_id": "44444444-4444-4444-8444-444444444441",
    "activity_name": "Story of a Raindrop",
    "learning_mode": "listen",
    "activity_type": "guided_audio",
    "activity_config": {
      "steps": [
        {
          "step_id": "evaporation",
          "spoken_text": "The sun warms the water. Some water changes into vapor and rises.",
          "accessible_text": "Step 1, evaporation: heat from the sun changes liquid water into water vapor, which rises into the air.",
          "earcon_key": "water_rise"
        }
      ]
    }
  },
  "request_id": "req_activity"
}
```

Use `spoken_text` for TTS and `accessible_text` for screen-reader/Braille presentation. Avoid visual-only instructions such as “look at the picture”.

---

## 9. Learning sessions and checkpoints

### 9.1 Start session

`POST /sessions`

Request:

```json
{
  "child_id": "11111111-1111-4111-8111-111111111111",
  "lesson_id": "44444444-4444-4444-8444-444444444441",
  "activity_id": "55555555-5555-4555-8555-555555555552"
}
```

The server verifies ownership and that the activity belongs to the lesson.

Response `201`:

```json
{
  "status": "success",
  "data": {
    "id": "66666666-6666-4666-8666-666666666661",
    "child_id": "11111111-1111-4111-8111-111111111111",
    "lesson_id": "44444444-4444-4444-8444-444444444441",
    "activity_id": "55555555-5555-4555-8555-555555555552",
    "session_status": "active",
    "started_at": "2026-12-20T12:10:00Z",
    "completed_at": null
  },
  "request_id": "req_session_create"
}
```

Starting a session marks lesson activity progress as `in_progress`; it does not mark the lesson completed.

### 9.2 Get/resume session

`GET /sessions/{session_id}`

Returns session status, current activity, latest checkpoint and simulation state if one exists. A GET request must not unexpectedly create a new simulation state; initialize it through an explicit operation or a clearly documented idempotent start action.

### 9.3 Update session

`PATCH /sessions/{session_id}`

Request example:

```json
{
  "session_status": "paused"
}
```

Allowed transitions must be validated. A session marked `completed` should not silently return to `active`; create a new session or define an explicit resume policy.

### 9.4 Save checkpoint

`POST /sessions/{session_id}/checkpoints`

Request:

```json
{
  "activity_id": "55555555-5555-4555-8555-555555555552",
  "current_step": "condensation_complete",
  "checkpoint_data": {
    "learning_mode": "explore",
    "tactile_prep_used": false
  },
  "completed": false
}
```

Response `201` returns the saved checkpoint. The server verifies the activity belongs to the session's lesson.

Checkpoint data must be a bounded, validated JSON object. Do not use it as an unrestricted dumping ground for arbitrary client data. Quiz answers and quiz scores belong in quiz tables, not checkpoint JSON.

---

## 10. Deterministic simulations

### 10.1 Get simulation state

`GET /sessions/{session_id}/simulations/{activity_id}`

Returns the current persisted state. If no state exists, either return a documented initial state without persisting it, or initialize it through an explicit idempotent start operation. Prefer explicit initialization to avoid side effects on GET.

Response:

```json
{
  "status": "success",
  "data": {
    "activity_id": "55555555-5555-4555-8555-555555555552",
    "simulation_type": "water_cycle",
    "current_stage": "evaporation",
    "state_data": {
      "temperature": "cool",
      "cloud_density": "none",
      "raining": false
    },
    "available_actions": ["increase_heat", "repeat"],
    "spoken_text": "The water is cool. What might happen if the sun warms it?",
    "accessible_text": "Stage: evaporation. The water is cool. Available actions: increase heat or repeat."
  },
  "request_id": "req_sim_state"
}
```

### 10.2 Execute simulation action

`POST /sessions/{session_id}/simulations/{activity_id}/actions`

Request:

```json
{
  "action": "increase_heat",
  "input_source": "voice",
  "parameters": {},
  "language": "en-IN",
  "include_audio": true
}
```

The client may send only an action in the server-provided allowlist for the current state. A free-form transcript must first be mapped to an allowlisted action; do not pass raw LLM-generated action names directly to the state machine.

Response:

```json
{
  "status": "success",
  "data": {
    "simulation_state": {
      "activity_id": "55555555-5555-4555-8555-555555555552",
      "simulation_type": "water_cycle",
      "current_stage": "condensation",
      "state_data": {
        "temperature": "warm",
        "cloud_density": "medium",
        "raining": false
      }
    },
    "outcome": {
      "outcome_code": "vapor_formed",
      "stage_completed": true,
      "sound_fx_key": "steam_whoosh",
      "earcon_key": "state_advance"
    },
    "narration": {
      "spoken_text": "The sun warmed the water. It changed into water vapor and rose into the air.",
      "accessible_text": "Evaporation: heat changed liquid water into water vapor, which rose into the air.",
      "audio_url": null
    },
    "available_actions": ["cool_cloud", "repeat"],
    "audio_status": "not_requested"
  },
  "request_id": "req_sim_action"
}
```

The deterministic state transition must be committed even if optional narration or TTS fails. Return a successful state result with `audio_url: null` and an appropriate warning/status rather than returning an error that encourages the client to repeat an already-applied action.

Use idempotency keys for action requests to prevent duplicate transitions after network retries.

---

## 11. AI conversational tutor

### 11.1 Send tutor message

`POST /sessions/{session_id}/tutor/messages`

Request:

```json
{
  "message_text": "Why do clouds form?",
  "language": "en-IN",
  "input_source": "voice",
  "include_audio": true
}
```

For voice input, Flutter first calls `/voice/transcribe` and sends the returned transcript as `message_text`. The backend may later offer a combined audio-to-tutor endpoint, but it is not part of this contract.

Response `201`:

```json
{
  "status": "success",
  "data": {
    "conversation_id": "99999999-9999-4999-8999-999999999991",
    "user_message": {
      "id": "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa1",
      "sender": "child",
      "message_text": "Why do clouds form?",
      "created_at": "2026-12-20T12:14:00Z"
    },
    "tutor_message": {
      "id": "aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaa2",
      "sender": "tutor",
      "spoken_text": "Clouds form when water vapor rises, cools, and changes into tiny water droplets.",
      "accessible_text": "Clouds form when water vapor in the air cools and condenses into tiny water droplets or ice crystals.",
      "audio_url": null,
      "created_at": "2026-12-20T12:14:02Z"
    },
    "grounded_in_curriculum": true,
    "safety_validated": true,
    "audio_status": "not_requested"
  },
  "request_id": "req_tutor_message"
}
```

Rules:
- Limit message length (for example, 1–500 characters).
- Use lesson/session context and approved curriculum retrieval where available.
- Validate response length, age appropriateness, language and factual grounding.
- Do not let the tutor control simulation state or grade quiz answers.
- If a provider fails, return a safe error or a controlled fallback. Do not invent an answer.
- Store both `spoken_text` and `accessible_text` for tutor messages, or store a canonical text plus generated variants with a clearly defined persistence strategy. This contract recommends storing both to preserve what was actually presented.

### 11.2 Get tutor history

`GET /sessions/{session_id}/tutor/messages?limit=50&cursor=...`

Return messages in chronological order with `sender`, `message_text` or the dual text fields, and timestamps. Enforce session ownership and pagination.

---

## 12. Voice processing

### 12.1 Speech-to-text

`POST /voice/transcribe`  
Content type: `multipart/form-data`

Fields:
- `audio`: required file.
- `language`: optional `en-IN` or `hi-IN`.
- `session_id`: optional UUID for authorization/context; if provided, verify it belongs to the authenticated account.

Initial implementation limits (configurable after testing):
- Accept WAV/MP3/M4A only if supported by the chosen Sarvam API version and tested conversion pipeline.
- Set a conservative upload limit, e.g. 10 MB.
- Set a maximum recording duration, e.g. 30 seconds.
- Validate actual file content, not only filename or MIME type.
- Reject empty, corrupt or unsupported files.

Response for clear speech:

```json
{
  "status": "success",
  "data": {
    "transcript": "increase heat",
    "language": "en-IN",
    "confidence": 0.94,
    "needs_retry": false,
    "recovery_reason": null,
    "recovery_prompt": null
  },
  "request_id": "req_transcribe"
}
```

Response for unclear speech:

```json
{
  "status": "success",
  "data": {
    "transcript": "",
    "language": "en-IN",
    "confidence": null,
    "needs_retry": true,
    "recovery_reason": "unclear_or_silent_audio",
    "recovery_prompt": {
      "spoken_text": "I did not hear that clearly. Please try again, choose a simpler option, or use another input method.",
      "accessible_text": "Audio was unclear or silent. Options: repeat, choose a simpler option, or use another input method."
    }
  },
  "request_id": "req_transcribe_retry"
}
```

Do not assume the STT provider returns a calibrated confidence score. If it does not, return `null` rather than fabricating one. Silence detection should be performed using a documented audio-processing rule/provider signal; do not infer silence solely from a low confidence score.

Raw audio is processed ephemerally and deleted after transcription unless a separately consented, documented need exists. Do not log raw audio or transcripts containing unnecessary personal information.

### 12.2 Text-to-speech

`POST /voice/synthesize`

Request:

```json
{
  "spoken_text": "Great job! You found one half.",
  "language": "en-IN",
  "speech_speed": 0.9
}
```

Response:

```json
{
  "status": "success",
  "data": {
    "audio_url": "https://<signed-storage-url>",
    "content_type": "audio/mpeg",
    "duration_ms": 2400,
    "expires_at": "2026-12-20T12:45:00Z"
  },
  "request_id": "req_synthesize"
}
```

The signed URL must be short-lived and scoped to the generated asset. Do not expose permanent public storage paths for child-specific content. If TTS is unavailable, return a documented provider error or allow the client to use an approved local fallback with `spoken_text`; never imply audio was generated when it was not.

Provider model names and supported formats must be confirmed against the currently deployed Sarvam API version before implementation.

---

## 13. Quizzes and assessment

### 13.1 Get lesson quiz

`GET /lessons/{lesson_id}/quiz?language=en-IN`

Quizzes are curated and stored in the database for v1. Do not generate answer keys dynamically with an LLM.

Response:

```json
{
  "status": "success",
  "data": {
    "id": "bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbb1",
    "lesson_id": "44444444-4444-4444-8444-444444444441",
    "title": "Water Cycle Check-In",
    "difficulty_level": "easy",
    "questions": [
      {
        "id": "cccccccc-cccc-4ccc-8ccc-ccccccccccc1",
        "question_type": "voice_short_answer",
        "spoken_text": "What happens when the sun warms water in a puddle?",
        "accessible_text": "Question 1: What happens when the sun warms water in a puddle?",
        "answer_input_modes": ["voice", "text", "braille"],
        "earcon_key": "quiz_question"
      }
    ]
  },
  "request_id": "req_quiz_get"
}
```

Never send `correct_answer`, hidden grading rules or answer-key metadata to Flutter.

### 13.2 Start quiz attempt

`POST /sessions/{session_id}/quizzes/{quiz_id}/attempts`

Response `201`:

```json
{
  "status": "success",
  "data": {
    "id": "dddddddd-dddd-4ddd-8ddd-ddddddddddd1",
    "session_id": "66666666-6666-4666-8666-666666666661",
    "quiz_id": "bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbb1",
    "score": 0,
    "total_questions": 3,
    "attempt_number": 1,
    "status": "in_progress",
    "completed_at": null
  },
  "request_id": "req_quiz_attempt"
}
```

### 13.3 Submit answer

`POST /quiz-attempts/{attempt_id}/responses`

Request:

```json
{
  "question_id": "cccccccc-cccc-4ccc-8ccc-ccccccccccc1",
  "response_text": "water turns into vapor",
  "language": "en-IN",
  "input_source": "voice"
}
```

For voice answers, the client transcribes first and submits the transcript. The server verifies that the question belongs to the quiz associated with the attempt.

Response for incorrect answer:

```json
{
  "status": "success",
  "data": {
    "response": {
      "id": "eeeeeeee-eeee-4eee-8eee-eeeeeeeeeee1",
      "attempt_id": "dddddddd-dddd-4ddd-8ddd-ddddddddddd1",
      "question_id": "cccccccc-cccc-4ccc-8ccc-ccccccccccc1",
      "is_correct": false,
      "response_number": 1
    },
    "feedback": {
      "earcon_key": "try_again_gentle",
      "spoken_text": "Good try. The sun warms the water and changes some of it into vapor. Would you like to try again?",
      "accessible_text": "Not quite. Heat changes liquid water into water vapor. Options: try again or move on."
    },
    "allow_retry": true,
    "next_action": "retry_or_move_on"
  },
  "request_id": "req_quiz_response"
}
```

### 13.4 Quiz scoring rules — normative v1 policy

Use these rules consistently in backend, frontend and evaluation:

1. A question contributes at most one point.
2. The first correct answer earns the point.
3. A correct answer after one or more incorrect retries also earns the point, but the attempt records the number of responses and retries.
4. An incorrect answer does not immediately reduce the score.
5. If the child chooses “move on” or reaches the configured retry limit, the question is marked skipped/incorrect and earns zero.
6. A question cannot be answered after the attempt is completed.
7. Each question can have a configurable retry limit. Recommended default: two retries after the first response.
8. The server, not the client, calculates score and completion.
9. A quiz attempt is complete only when all questions are answered or explicitly skipped.
10. `score` is the number of questions eventually answered correctly; `total_questions` is fixed for that quiz attempt.

Store every response, including retries, with `response_number`, `is_correct`, and timestamps. Store a final per-question outcome or derive it deterministically from responses. The first incorrect response followed by a correct retry should not be counted as a wrong final question.

The response endpoint should accept an explicit action for moving on, for example:

```json
{
  "question_id": "cccccccc-cccc-4ccc-8ccc-ccccccccccc1",
  "action": "skip"
}
```

Do not require a fake `response_text` for a skipped question. Model `action` as `answer` or `skip`; require `response_text` only for `answer`.

### 13.5 Complete quiz attempt

`POST /quiz-attempts/{attempt_id}/complete`

Only allow completion when all questions are resolved according to the retry/skip rules. Calculate score on the server.

Response:

```json
{
  "status": "success",
  "data": {
    "attempt": {
      "id": "dddddddd-dddd-4ddd-8ddd-ddddddddddd1",
      "score": 2,
      "total_questions": 3,
      "attempt_number": 1,
      "status": "completed",
      "completed_at": "2026-12-20T12:25:00Z"
    },
    "summary": {
      "spoken_text": "You finished the quiz. You answered two out of three questions correctly.",
      "accessible_text": "Quiz complete. Score: 2 out of 3.",
      "next_actions": ["next_lesson", "replay_lesson", "exit"]
    }
  },
  "request_id": "req_quiz_complete"
}
```

Completing an attempt is idempotent: a repeated completion request returns the already-completed result rather than recalculating or creating another attempt.

---

## 14. Learning progress

### 14.1 Get child progress

`GET /children/{child_id}/progress?subject_id=<uuid>`

Response:

```json
{
  "status": "success",
  "data": {
    "child_id": "11111111-1111-4111-8111-111111111111",
    "lessons": [
      {
        "lesson_id": "44444444-4444-4444-8444-444444444441",
        "lesson_title": "Water Cycle",
        "activity_progress": {
          "completion_status": "completed",
          "last_accessed_at": "2026-12-20T12:25:00Z"
        },
        "quiz_results": {
          "attempts_count": 1,
          "best_score": 2,
          "latest_score": 2,
          "total_questions": 3,
          "last_completed_at": "2026-12-20T12:25:00Z"
        }
      }
    ],
    "next_cursor": null
  },
  "request_id": "req_progress"
}
```

Do not conflate activity completion with quiz performance. A child may complete the learning activity without completing the quiz, or may need multiple quiz attempts.

---

## 15. Data model alignment

The following is the logical v1 model. Map it to existing table names before migrations.

| Entity | Important fields | Relationships |
|---|---|---|
| `ChildProfile` | `id`, `owner_user_id`, `display_name`, `age`, `class_level`, `preferred_language`, `created_at` | Owned by auth user |
| `AccessibilityPreference` | `id`, `child_id`, `braille_enabled`, `braille_input_preference`, `refreshable_display_preferred`, `speech_speed`, `audio_enabled` | 1:1 child |
| `Subject` | `id`, `name`, `description`, `display_order` | 1:N lessons |
| `Lesson` | `id`, `subject_id`, `class_level`, `is_published`, `display_order`, `estimated_minutes` | N:1 subject |
| `LessonTranslation` (if existing schema uses it) | `lesson_id`, `language_code`, `title`, `description`, content fields | 1:N lesson |
| `LessonActivity` | `id`, `lesson_id`, `activity_name`, `learning_mode`, `activity_type`, `activity_config` | N:1 lesson |
| `LearningSession` | `id`, `child_id`, `lesson_id`, `activity_id`, `session_status`, timestamps | N:1 child/lesson |
| `ActivityCheckpoint` | `id`, `session_id`, `activity_id`, `current_step`, `checkpoint_data`, `completed` | N:1 session |
| `SimulationState` | `id`, `session_id`, `activity_id`, `simulation_type`, `current_stage`, `state_data` | N:1 session |
| `TutorConversation` | `id`, `session_id`, `language`, timestamps | 1:N messages |
| `TutorMessage` | `id`, `conversation_id`, `sender`, `message_text`, `spoken_text`, `accessible_text`, timestamps | N:1 conversation |
| `Quiz` | `id`, `lesson_id`, `title`, `difficulty_level` | N:1 lesson |
| `QuizQuestion` | `id`, `quiz_id`, `question_text`, `question_type`, `correct_answer`, `explanation`, retry config | N:1 quiz |
| `QuizAttempt` | `id`, `session_id`, `quiz_id`, `score`, `total_questions`, `attempt_number`, `status`, `completed_at` | N:1 session/quiz |
| `QuizResponse` | `id`, `attempt_id`, `question_id`, `response_text`, `is_correct`, `response_number`, timestamps | N:1 attempt/question |
| `LearningProgress` | `id`, `child_id`, `lesson_id`, `completion_status`, `last_accessed_at` | Unique child + lesson |

### Important schema notes

- The source schema reportedly already uses `lesson_translations`, `is_published`, `display_order`, `estimated_minutes` and `difficulty`. Preserve these unless the team explicitly approves a migration.
- Prefer `LessonTranslation` over a single `Lesson.language` column when one lesson has multiple language versions.
- Add `owner_user_id` to the child profile (or an equivalent ownership join table) before exposing child profile endpoints.
- `TutorMessage` should persist both text variants if they are independently generated and presented.
- `QuizAttempt` needs an explicit status (`in_progress`, `completed`, optionally `abandoned`).
- Add uniqueness constraints and foreign keys for ownership and relationships.
- Store `correct_answer` only server-side. Never expose it in lesson quiz responses.

---

## 16. Error codes

| HTTP | Code | Meaning |
|---|---|---|
| 400 | `VALIDATION_ERROR` | Invalid request body or parameter |
| 400 | `UNSUPPORTED_LANGUAGE` | Language not supported |
| 400 | `INVALID_AUDIO_FORMAT` | Unsupported/corrupt audio |
| 400 | `INVALID_SIMULATION_ACTION` | Action not allowed in current state |
| 401 | `UNAUTHORIZED` | Missing/invalid/expired token |
| 403 | `FORBIDDEN` | Authenticated user lacks permission |
| 404 | `CHILD_NOT_FOUND` | Child missing or not visible to caller |
| 404 | `LESSON_NOT_FOUND` | Lesson unavailable |
| 404 | `ACTIVITY_NOT_FOUND` | Activity unavailable |
| 404 | `SESSION_NOT_FOUND` | Session missing or not visible |
| 404 | `QUIZ_NOT_FOUND` | Quiz unavailable |
| 404 | `ATTEMPT_NOT_FOUND` | Attempt missing or not visible |
| 409 | `ATTEMPT_ALREADY_COMPLETED` | Attempt is already finalized |
| 409 | `INVALID_STATE_TRANSITION` | Session/simulation transition not allowed |
| 413 | `PAYLOAD_TOO_LARGE` | Audio upload too large |
| 415 | `UNSUPPORTED_MEDIA_TYPE` | Unsupported content type |
| 429 | `RATE_LIMITED` | Request/provider rate limit reached |
| 500 | `INTERNAL_ERROR` | Unexpected server error |
| 502 | `UPSTREAM_AI_ERROR` | AI provider failed |
| 502 | `UPSTREAM_VOICE_ERROR` | Speech provider failed |
| 503 | `SERVICE_UNAVAILABLE` | Temporarily unavailable |

For authorization failures involving child-owned resources, consider returning `404` rather than `403` to avoid confirming the existence of another user's child/session.

---

## 17. Flutter screen-to-API mapping

| Flutter screen/feature | API calls |
|---|---|
| Welcome | Optional `GET /health`; local welcome audio |
| Parent/educator sign-in | Supabase Auth SDK |
| Profile setup | `POST /children` |
| Returning profile selection | `GET /children`, `GET /children/{id}` |
| Language selection | `PATCH /children/{id}` |
| Accessibility setup | `GET/PUT /children/{id}/accessibility` |
| Home | `GET /subjects`, `GET /children/{id}/progress` |
| Subject selection | `GET /subjects/{subject_id}/lessons` |
| Lesson introduction | `GET /lessons/{lesson_id}` |
| Start/resume lesson | `POST /sessions`, `GET /sessions/{session_id}` |
| Listen | `GET /lessons/{lesson_id}/activities/{activity_id}`, checkpoint API |
| Explore | Simulation state/action APIs |
| Tutor | Tutor message APIs; STT first for voice |
| Read & Touch | Activity content API; OS accessibility/Braille support |
| Quiz | Quiz, attempt and response APIs |
| Quiz result | Complete attempt API |
| Progress | `GET /children/{child_id}/progress` |

---

## 18. Open decisions to confirm before implementation

These are explicit team decisions, not assumptions to silently implement:

1. **Existing schema reconciliation:** Confirm actual table names, columns and migration history. The existing `lesson_translations` model appears to differ from the initial ER diagram.
2. **Ownership migration:** Decide how existing child rows will be associated with Supabase Auth users before enabling mandatory ownership.
3. **Auth implementation:** Confirm whether FastAPI verifies Supabase JWTs directly and whether the backend uses a service-role database client. If so, enforce ownership in every service method.
4. **Quiz policy:** The retry/scoring rules in Section 13.4 are the proposed v1 default; team must approve them.
5. **Audio limits:** Validate upload size, duration and supported formats against the chosen Sarvam API and device recording pipeline.
6. **Audio retention:** Confirm signed URL expiry and storage lifecycle. Raw input audio should not be retained by default.
7. **Tutor persistence:** Confirm whether both text variants are stored or one is derived. This contract recommends storing both.
8. **Tactile metadata:** Decide whether tactile guidance belongs in structured columns or validated `activity_config` JSON.
9. **Returning user flow:** Returning users should normally go to the home screen or resume prompt. Language/accessibility settings remain available from settings rather than being forced every launch.
10. **Provider versions:** Confirm current Sarvam STT/TTS and Mistral model/API names during implementation; do not hard-code unverified model names in the contract.

---

## 19. Recommended implementation order

Build a vertical slice before implementing every module:

1. Health check and FastAPI app structure.
2. Supabase JWT verification and child ownership.
3. Create/list/get child profile.
4. List subjects and lessons.
5. Get lesson detail and activity content.
6. Start session and save/resume checkpoint.
7. Implement one deterministic Water Cycle simulation.
8. Add STT and tutor request flow.
9. Add TTS with graceful fallback.
10. Add curated quiz, retry and scoring.
11. Add progress aggregation.
12. Test TalkBack, Braille compatibility and the full child journey on supported Android devices.

For each endpoint, write Pydantic request/response schemas, service-level ownership checks and tests before integrating the Flutter screen. Use mock JSON on Flutter while the backend is being developed.

---

## 20. Acceptance checklist

- [ ] All protected endpoints verify the Supabase JWT.
- [ ] Every child/session/attempt query enforces ownership.
- [ ] No provider secrets are present in Flutter or API responses.
- [ ] Existing schema and migrations are reconciled.
- [ ] `spoken_text` and `accessible_text` are present on child-facing content.
- [ ] No visual-only instructions are required to complete a lesson.
- [ ] Simulation outcomes are deterministic and action allowlists are enforced.
- [ ] A repeated action request cannot apply the same transition twice.
- [ ] Quiz answer keys are never returned to Flutter.
- [ ] Retry, skip and scoring rules are implemented consistently.
- [ ] Activity progress and quiz outcomes remain separate.
- [ ] Raw audio is not retained by default.
- [ ] Provider failures do not corrupt simulation or quiz state.
- [ ] Error responses do not leak stack traces or secrets.
- [ ] TalkBack and supported Braille workflows are tested on actual devices.

**End of contract.**
