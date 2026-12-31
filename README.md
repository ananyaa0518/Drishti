# Drishti

> A voice-first, accessible learning app built for blind children aged **6–10**.

Drishti makes learning accessible for blind children through voice-led lessons, interactive activities, an AI tutor, screen readers, and Braille-friendly content.

---

## The Problem

Most digital learning apps for children are designed around visual content:

- Topics like the **water cycle** and **fractions** are often taught using diagrams and drag-and-drop activities that are difficult to use with screen readers.
- Blind children aged 6–10 may need an adult's help just to navigate menus, read questions, or understand activities.
- Children who learn in **Hindi** or **Indian English** have fewer interactive and age-appropriate learning tools designed around their needs.

As a result, children may depend on others for tasks that should be possible to do independently.

---

## Our Solution

Drishti gives blind children a friendly and welcoming space to learn school topics more independently. They can listen to lessons, explore concepts through simple activities, ask questions, and practise what they have learned—all at their own pace.

The app is built with **Flutter** and designed to work with TalkBack, larger touch targets, adjustable text sizes, and screen-reader-friendly content that can also be used with compatible Braille displays.

Its backend supports:

- Lessons in **English and Hindi**.
- Simple, step-by-step activities that help children understand concepts by exploring them.
- An **AI Tutor powered by Mistral** that answers questions about lessons.
- **Speech recognition and voice responses powered by Sarvam AI**, allowing children to interact using their voices.
- Friendly quizzes where children can try again, skip questions, and track their learning progress.

All third-party API keys are securely stored on the backend.

**Our goal:** Make learning more accessible and help blind children explore, understand, and learn with greater confidence and independence.

---

## Features

### Three Learning Modes
- **Listen:** Short audio lessons with playback and speed controls.
- **Explore:** Interactive simulations where children predict, experiment, and learn (e.g. all five stages of the Water Cycle).
- **Read & Touch:** Accessible text, clear headings, and optional hands-on activities.

### Demo Lessons
- **Science:** Water Cycle
- **Math:** Understanding Fractions
- **Hindi:** Story Comprehension
- **English:** Vocabulary & Sentences

### More Features
- **Child Profile:** Local onboarding with language and accessibility preferences. No login needed.
- **AI Tutor:** Ask questions by voice or text, with lesson-based, child-friendly answers.
- **Voice Support:** Speech input and audio responses.
- **Quizzes:** Gentle hints, unlimited retries, and backend-calculated scores.
- **Progress:** Track lesson, activity, and quiz completion.
- **Accessibility:** Flutter Semantics, TalkBack support, large touch targets, high-contrast themes, and separate spoken and accessible text.

---
## Effective Use of GenAI

Drishti integrates **Mistral AI** as a lesson-aware tutor that provides child-friendly explanations, answers questions, and offers hints in Hindi and English. Combined with **Gnani AI's speech services**, children can ask questions using their voice and automatically hear AI-generated responses, making learning more interactive and independent.

---
# Architecture
                         DRISHTI FLUTTER APP
                                  |
                 +----------------+----------------+
                 |                |                |
              LISTEN           EXPLORE        READ & TOUCH
                 |                |                |
                 +----------------+----------------+
                                  |
                           FASTAPI BACKEND
                                  |
          +-----------------------+-----------------------+
          |                       |                       |
      CURRICULUM              SIMULATIONS                QUIZZES
      (Lessons & Content)     (Interactive Learning)    (Assessment)
          |                       |                       |
          +-----------------------+-----------------------+
                                  |
                         AI & VOICE SERVICES
                                  |
                   +--------------+--------------+
                   |                             |
              MISTRAL AI                     Gnani AI
              AI TUTOR                       SPEECH SERVICES
              Lesson-aware                   STT (Speech-to-Text)
              explanations                   TTS (Text-to-Speech)
              and guidance                   Hindi & English

--- 
## Tech Stack

- **Frontend:** Flutter, Dart
- **Backend:** Python, FastAPI, Pydantic
- **AI Tutor:** Mistral AI API
- **Speech-to-Text (STT):** Gnani AI Prisma
- **Text-to-Speech (TTS):** Gnani AI Timbre
- **Accessibility:** Flutter Semantics, Android TalkBack, Braille-display compatibility
- **Audio:** `just_audio`, audio recording
- **Database:** Mock data with in-memory repositories (Supabase integration planned for later)
- **API Communication:** REST APIs, JSON
- **Testing:** pytest, Flutter Test, Flutter Analyze
- **Tools:** Git, GitHub, Android Studio, VS Code

---
## Run Locally

**Backend**
```bash
cd backend
pip install -r requirements.txt
uvicorn app.main:app --reload
```

**Frontend**
```bash
cd frontend
flutter pub get
flutter run -d chrome
```

**Tests**
```bash
cd backend && pytest
cd frontend && flutter test
```

Add Mistral and Gnani keys to `backend/.env` for live AI and voice features.

## Folder Structure

```text
drishti/
├── backend/                     # FastAPI backend (single source of truth for learning)
│   ├── app/
│   │   ├── main.py              # App entry point & /api/ router wiring
│   │   ├── api/routes/          # health, subjects, lessons, sessions, simulations,
│   │   │                        # tutor, voice, quizzes, progress, auth (deferred)
│   │   ├── core/                # config (.env) and JWT security helper
│   │   ├── db/                  # Optional lazy Supabase client
│   │   ├── repositories/        # Interfaces + in-memory demo data (en-IN & hi-IN)
│   │   ├── schemas/             # Pydantic request/response models
│   │   └── services/            # Deterministic sim/quiz/progress + Mistral & Sarvam
│   ├── tests/                   # pytest API & provider tests
│   ├── requirements.txt
│   └── .env.example
│
├── frontend/                    # Flutter app (Android-first, web-ready)
│   ├── lib/
│   │   ├── main.dart
│   │   ├── app/                 # DrishtiApp & GoRouter routes
│   │   ├── core/                # theme, constants, API client, localization, storage
│   │   ├── data/                # models + API repositories + local profile repo
│   │   ├── features/            # onboarding, profile, home, subjects, lessons,
│   │   │                        # learning modes, tutor, quiz, progress, settings
│   │   ├── services/            # audio playback (just_audio) & recorder abstraction
│   │   └── shared/              # reusable accessible buttons, cards, dialogs, states
│   ├── test/                    # API, integration & accessibility semantics tests
│   └── pubspec.yaml
│
├── docs/
│   └── architecture/            # user flow, backend architecture, ERD & API contracts
│
├── .env.example
├── .gitignore
└── README.md
```

---

## Future Roadmap 

1. **Personalized AI Learning:** Adaptive learning paths based on each child's pace, progress, and learning needs.

2. **Multilingual Expansion:** Support more Indian languages to make accessible education available across diverse communities.

3. **Advanced Tactile Learning:** Introduce interactive tactile diagrams and hands-on learning activities for experiential education.

4. **Educator Dashboard:** Enable teachers and special educators to monitor progress, identify learning gaps, and personalize support.

---

*Built with care for accessibility—no child should need sight to feel curious and capable.*
