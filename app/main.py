from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.api.routes import health, subjects, lessons

app = FastAPI(
    title="Drishti API",
    description="AI-powered accessible learning platform",
    version="1.0.0"
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["*"],
    allow_headers=["*"]
)

app.include_router(health.router, prefix="/api", tags=["Health"])
app.include_router(subjects.router, prefix="/api", tags=["Subjects"])
app.include_router(lessons.router, prefix="/api", tags=["Lessons"])


@app.get("/")
def home():
    return {"message": "Welcome to Drishti API"}