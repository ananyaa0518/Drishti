from datetime import datetime
from typing import Any, Dict, List, Literal, Optional

from pydantic import BaseModel, Field

LanguageCode = Literal["en-IN", "hi-IN"]
LearningMode = Literal["listen", "explore", "read_touch"]
QuestionStatus = Literal["unanswered", "incorrect_attempt", "correct", "skipped"]


class SubjectOut(BaseModel):
    id: str
    name: str
    description: str
    spoken_text: str
    accessible_text: str
    icon_key: str
    lesson_count: int
    display_order: int


class LessonSectionOut(BaseModel):
    id: str
    order: int
    title: str
    spoken_text: str
    accessible_text: str
    braille_text: str
    tactile_activity: Optional[str] = None


class LessonSummaryOut(BaseModel):
    id: str
    subject_id: str
    title: str
    description: str
    class_level: str
    estimated_minutes: int
    display_order: int
    supported_languages: List[str]
    spoken_text: str
    accessible_text: str


class LessonDetailOut(LessonSummaryOut):
    learning_objectives: List[str]
    tactile_prep_spoken: Optional[str] = None
    tactile_prep_accessible: Optional[str] = None
    available_modes: List[LearningMode]
    sections: List[LessonSectionOut]
    has_simulation: bool


class SessionCreateIn(BaseModel):
    lesson_id: str = Field(min_length=1)
    learning_mode: LearningMode = "listen"
    language: LanguageCode = "en-IN"


class CheckpointIn(BaseModel):
    learning_mode: LearningMode
    section_index: int = Field(default=0, ge=0)
    simulation_stage_id: Optional[str] = None
    completed: bool = False


class SessionOut(BaseModel):
    id: str
    lesson_id: str
    learning_mode: LearningMode
    language: LanguageCode
    section_index: int
    simulation_stage_id: Optional[str] = None
    started_at: datetime
    updated_at: datetime


class SimulationPredictionOut(BaseModel):
    id: str
    label: str


class SimulationStageOut(BaseModel):
    id: str
    order: int
    title: str
    prompt: str
    action_label: str
    predictions: List[SimulationPredictionOut]
    has_next_stage: bool


class SimulationStateOut(BaseModel):
    session_id: str
    lesson_id: str
    current_stage: SimulationStageOut
    total_stages: int
    selected_prediction_id: Optional[str] = None
    action_executed: bool = False
    completed: bool = False


class SimulationActionIn(BaseModel):
    action: Literal["predict", "perform_action", "next_stage", "reset"]
    prediction_id: Optional[str] = None


class SimulationActionOut(BaseModel):
    state: SimulationStateOut
    feedback_spoken: Optional[str] = None
    feedback_accessible: Optional[str] = None
    is_correct_prediction: Optional[bool] = None
    outcome_title: Optional[str] = None
    outcome_explanation: Optional[str] = None
    sound_fx_key: Optional[str] = None


class TutorMessageIn(BaseModel):
    message_text: str = Field(min_length=1, max_length=500)
    language: LanguageCode = "en-IN"


class TutorMessageOut(BaseModel):
    id: str
    sender: Literal["child", "tutor"]
    spoken_text: str
    accessible_text: str
    language: LanguageCode
    matched: Optional[bool] = None
    provider: Literal["mock", "mistral", "ollama", "user"] = "mock"
    error_code: Optional[str] = None
    created_at: datetime


class TutorHistoryOut(BaseModel):
    session_id: str
    lesson_id: str
    messages: List[TutorMessageOut]


class VoiceTranscribeIn(BaseModel):
    audio_base64: Optional[str] = None
    filename: Optional[str] = None
    language: LanguageCode = "en-IN"


class VoiceTranscribeOut(BaseModel):
    transcript: str
    language: LanguageCode
    confidence: Optional[float] = None
    needs_retry: bool
    provider: Literal["mock", "gnani"] = "mock"
    error_code: Optional[str] = None
    note: Optional[str] = None


class VoiceSynthesizeIn(BaseModel):
    spoken_text: str = Field(min_length=1, max_length=1000)
    language: LanguageCode = "en-IN"
    speech_speed: float = Field(default=1.0, ge=0.5, le=1.5)


class VoiceSynthesizeOut(BaseModel):
    audio_available: bool
    audio_url: Optional[str] = None
    audio_base64: Optional[str] = None
    content_type: Optional[str] = None
    audio_bytes_length: Optional[int] = None
    spoken_text: str
    language: LanguageCode
    provider: Literal["mock", "gnani"] = "mock"
    error_code: Optional[str] = None
    note: Optional[str] = None


class QuizQuestionOut(BaseModel):
    """Public question schema — deliberately omits correct_answer."""

    id: str
    lesson_id: str
    spoken_text: str
    accessible_text: str
    options: List[str]


class QuizOut(BaseModel):
    quiz_id: str
    lesson_id: str
    title: str
    language: LanguageCode
    total_questions: int
    questions: List[QuizQuestionOut]


class QuizAttemptOut(BaseModel):
    id: str
    session_id: str
    quiz_id: str
    lesson_id: str
    language: LanguageCode
    current_index: int
    total_questions: int
    score: int
    skipped_count: int
    question_states: Dict[str, QuestionStatus]
    completed: bool
    completed_at: Optional[datetime] = None


class QuizAnswerIn(BaseModel):
    question_id: str = Field(min_length=1)
    selected_option: Optional[str] = None
    skip: bool = False


class QuizAnswerFeedbackOut(BaseModel):
    question_id: str
    status: QuestionStatus
    is_correct: bool
    can_retry: bool
    spoken_text: str
    accessible_text: str
    attempt: QuizAttemptOut


class LessonProgressOut(BaseModel):
    lesson_id: str
    lesson_title: str
    started: bool
    completed: bool
    completion_status: Literal["not_started", "in_progress", "completed"]
    completed_modes: List[LearningMode]
    quiz_completed: bool
    progress_percentage: float
    current_learning_mode: Optional[LearningMode] = None
    current_section: int = 0
    last_accessed_at: Optional[datetime] = None


class QuizResultSummaryOut(BaseModel):
    attempt_id: str
    lesson_id: str
    score: int
    total_questions: int
    skipped_count: int
    completed_at: datetime


class ProgressSummaryOut(BaseModel):
    lessons_started: int
    lessons_completed: int
    lessons: List[LessonProgressOut]
    quiz_results: List[QuizResultSummaryOut]
    metadata: Dict[str, Any] = Field(default_factory=dict)
    
class VoiceAskIn(VoiceTranscribeIn):
    session_id: str