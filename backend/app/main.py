from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.api.routes import (
    auth,
    health,
    lessons,
    progress,
    quizzes,
    sessions,
    simulations,
    subjects,
    tutor,
    voice,
)

app = FastAPI(
    title="Drishti API",
    description="Voice-first accessible learning platform for blind children aged 6-10",
    version="1.0.0",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(health.router, prefix="/api", tags=["Health"])
app.include_router(subjects.router, prefix="/api", tags=["Subjects"])
app.include_router(lessons.router, prefix="/api", tags=["Lessons"])
app.include_router(sessions.router, prefix="/api", tags=["Sessions"])
app.include_router(simulations.router, prefix="/api", tags=["Simulations"])
app.include_router(tutor.router, prefix="/api", tags=["AI Tutor"])
app.include_router(voice.router, prefix="/api", tags=["Voice"])
app.include_router(quizzes.router, prefix="/api", tags=["Quizzes"])
app.include_router(progress.router, prefix="/api", tags=["Progress"])
app.include_router(auth.router, prefix="/api", tags=["Authentication (Deferred)"])


@app.get("/")
def home():
    return {"message": "Welcome to Drishti API"}
