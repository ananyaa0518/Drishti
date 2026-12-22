# Drishti

An AI-powered, voice-first, accessible learning platform designed for blind children aged 6–10.

## Overview

**Drishti** helps young blind learners build foundational knowledge independently through audio guidance, tactile-friendly interactions, and structured bilingual lessons (English and Hindi). The repository is organized as a clean monorepo separating the Flutter mobile frontend, the FastAPI backend, and project documentation.

## Problem Being Addressed

Most digital learning apps for children rely heavily on visual layouts, dense text, and image-based interactions, leaving blind and severely visually impaired children excluded from independent self-paced learning. Drishti addresses this gap by putting voice guidance, screen-reader friendliness, audio cues, and accessible navigation at the core of the learning experience.

## Target Users

- **Primary users:** Blind children aged **6–10 years** (primary school learners)
- **Secondary stakeholders:** Parents, special educators, and caregivers supporting early learning

## Core Learning Modes

1. **Listen** — Guided audio storytelling and spoken explanations with clear pacing and earcons.
2. **Explore** — Interactive, voice-assisted discovery of concepts and topics through structured prompts.
3. **Read & Touch** — Braille-focused and tactile-friendly learning exercises paired with audio feedback.

## Technology Stack

| Layer | Technologies |
| --- | --- |
| **Frontend** | Flutter, Dart, `go_router`, `just_audio`, `flutter_tts`, `speech_to_text`, `supabase_flutter`, `google_fonts` |
| **Backend** | Python, FastAPI, Uvicorn, Pydantic / `pydantic-settings`, `python-dotenv` |
| **Database & Platform** | Supabase (PostgreSQL, REST API) |

## Repository Structure

```text
drishti/
├── frontend/                  # Flutter application
│   ├── android/
│   ├── ios/
│   ├── linux/
│   ├── macos/
│   ├── web/
│   ├── windows/
│   ├── assets/
│   ├── lib/
│   ├── test/
│   ├── pubspec.yaml
│   └── analysis_options.yaml
├── backend/                   # FastAPI backend & Supabase integration
│   ├── app/
│   │   ├── __init__.py
│   │   ├── main.py
│   │   ├── core/              # Settings and configuration
│   │   ├── api/               # API routes (health, subjects, lessons)
│   │   ├── models/            # Data models (planned)
│   │   ├── schemas/           # Pydantic schemas (planned)
│   │   ├── services/          # Business logic services (planned)
│   │   └── db/                # Supabase client setup
│   ├── tests/                 # Backend tests (planned)
│   ├── requirements.txt
│   └── .env.example
├── docs/                      # Project documentation (workflow, architecture, ER diagram, API, accessibility)
├── README.md
├── .gitignore
└── .env.example
```

## Frontend Setup (Flutter)

Prerequisites: Flutter SDK installed and configured (Dart SDK `^3.14.0`).

```bash
cd frontend
flutter pub get
flutter analyze
flutter run
```

## Backend Setup (FastAPI)

Prerequisites: Python 3.9+ (virtual environment recommended).

```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate      # On Windows: .venv\Scripts\activate
pip install -r requirements.txt
cp .env.example .env           # Fill in your real Supabase credentials
uvicorn app.main:app --reload
```

Once running, the API is available at `http://127.0.0.1:8000` and interactive docs at `http://127.0.0.1:8000/docs`.

### Existing API Endpoints

- `GET /` — API welcome message
- `GET /api/health` — Backend health check
- `GET /api/subjects` — List published subjects ordered by `display_order`
- `GET /api/lessons/{subject_id}?language=en-IN` — List published lessons and translations (`en-IN` or `hi-IN`)

## Environment Variable Configuration

Copy `backend/.env.example` to `backend/.env` and replace placeholder values with your own Supabase project credentials:

| Variable | Description |
| --- | --- |
| `SUPABASE_URL` | Your Supabase project URL (e.g., `https://your-project-ref.supabase.co`) |
| `SUPABASE_SECRET_KEY` | Your Supabase server-side secret/service key (keep private) |

> **Security note:** `.env` files are excluded from Git via `.gitignore`. Never commit real secrets, API keys, or service credentials to version control.

## Development Status

**Early setup / Monorepo restructuring complete.**

- Monorepo layout (`frontend/`, `backend/`, `docs/`) is established.
- Initial Flutter project scaffold with accessibility-oriented dependencies and screen structure is in place.
- Initial FastAPI backend with Supabase integration and health, subjects, and lessons endpoints is implemented.
- Documentation, tests, and full product feature implementation are planned next.
