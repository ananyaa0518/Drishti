from typing import Any, Dict, List

from app.repositories.interfaces import CurriculumRepository, SessionRepository
from app.schemas.demo import (
    SimulationActionIn,
    SimulationActionOut,
    SimulationPredictionOut,
    SimulationStageOut,
    SimulationStateOut,
)


class SimulationService:
    """Deterministic state-machine service for Explore-mode simulations."""

    def __init__(
        self,
        curriculum_repo: CurriculumRepository,
        session_repo: SessionRepository,
    ) -> None:
        self._curriculum = curriculum_repo
        self._sessions = session_repo

    def _to_stage_out(self, stage: Dict[str, Any]) -> SimulationStageOut:
        return SimulationStageOut(
            id=stage["id"],
            order=stage["order"],
            title=stage["title"],
            prompt=stage["prompt"],
            action_label=stage["action_label"],
            predictions=[
                SimulationPredictionOut(id=p["id"], label=p["label"])
                for p in stage["predictions"]
            ],
            has_next_stage=stage["next_stage_id"] is not None,
        )

    def _to_state_out(
        self,
        session_id: str,
        lesson_id: str,
        stages: List[Dict[str, Any]],
        raw: Dict[str, Any],
    ) -> SimulationStateOut:
        stage = next(
            (s for s in stages if s["id"] == raw["stage_id"]),
            stages[0],
        )
        return SimulationStateOut(
            session_id=session_id,
            lesson_id=lesson_id,
            current_stage=self._to_stage_out(stage),
            total_stages=len(stages),
            selected_prediction_id=raw.get("selected_prediction_id"),
            action_executed=bool(raw.get("action_executed", False)),
            completed=bool(raw.get("completed", False)),
        )

    def get_state(self, session_id: str, lesson_id: str) -> SimulationStateOut:
        stages = self._curriculum.get_simulation_stages(lesson_id)
        if not stages:
            raise ValueError(f"No simulation available for lesson '{lesson_id}'.")

        raw = self._sessions.get_simulation_state(session_id, lesson_id)
        if raw is None:
            raw = {
                "stage_id": stages[0]["id"],
                "selected_prediction_id": None,
                "action_executed": False,
                "completed": False,
            }
            self._sessions.save_simulation_state(session_id, lesson_id, raw)

        return self._to_state_out(session_id, lesson_id, stages, raw)

    def apply_action(
        self,
        session_id: str,
        lesson_id: str,
        payload: SimulationActionIn,
    ) -> SimulationActionOut:
        stages = self._curriculum.get_simulation_stages(lesson_id)
        if not stages:
            raise ValueError(f"No simulation available for lesson '{lesson_id}'.")

        raw = self._sessions.get_simulation_state(session_id, lesson_id) or {
            "stage_id": stages[0]["id"],
            "selected_prediction_id": None,
            "action_executed": False,
            "completed": False,
        }
        stage = next((s for s in stages if s["id"] == raw["stage_id"]), stages[0])

        feedback_spoken = None
        feedback_accessible = None
        is_correct = None
        outcome_title = None
        outcome_explanation = None
        sound_fx_key = None

        if payload.action == "predict":
            pred = next(
                (p for p in stage["predictions"] if p["id"] == payload.prediction_id),
                None,
            )
            if pred is None:
                raise ValueError("Invalid prediction_id for the current stage.")
            raw["selected_prediction_id"] = pred["id"]
            is_correct = bool(pred["is_correct"])
            feedback_spoken = pred["feedback"]
            feedback_accessible = pred["feedback"]

        elif payload.action == "perform_action":
            raw["action_executed"] = True
            outcome_title = stage["outcome_title"]
            outcome_explanation = stage["outcome_explanation"]
            feedback_spoken = stage["outcome_explanation"]
            feedback_accessible = f"{outcome_title}: {outcome_explanation}"
            sound_fx_key = stage.get("sound_fx_key")

        elif payload.action == "next_stage":
            next_id = stage.get("next_stage_id")
            if next_id is None:
                raw["completed"] = True
                feedback_spoken = "You completed the simulation!"
                feedback_accessible = "Simulation complete. You explored every stage."
            else:
                raw["stage_id"] = next_id
                raw["selected_prediction_id"] = None
                raw["action_executed"] = False

        elif payload.action == "reset":
            raw = {
                "stage_id": stages[0]["id"],
                "selected_prediction_id": None,
                "action_executed": False,
                "completed": False,
            }

        self._sessions.save_simulation_state(session_id, lesson_id, raw)
        return SimulationActionOut(
            state=self._to_state_out(session_id, lesson_id, stages, raw),
            feedback_spoken=feedback_spoken,
            feedback_accessible=feedback_accessible,
            is_correct_prediction=is_correct,
            outcome_title=outcome_title,
            outcome_explanation=outcome_explanation,
            sound_fx_key=sound_fx_key,
        )
