import '../../data/models/lesson_content.dart';

/// Pure, deterministic state machine for Explore-mode simulations.
/// Contains zero UI code and never relies on LLM-generated outcomes.
class SimulationEngine {
  SimulationEngine({
    required this.stages,
    String? initialStageId,
  }) : assert(stages.isNotEmpty, 'Simulation requires at least one stage') {
    if (initialStageId != null) {
      final found = stages.indexWhere((s) => s.id == initialStageId);
      _currentIndex = found >= 0 ? found : 0;
    }
  }

  final List<SimulationStage> stages;
  int _currentIndex = 0;
  String? _selectedPredictionId;
  bool _actionExecuted = false;
  bool _completed = false;

  int get currentIndex => _currentIndex;
  SimulationStage get currentStage => stages[_currentIndex];
  String? get selectedPredictionId => _selectedPredictionId;
  bool get actionExecuted => _actionExecuted;
  bool get isCompleted => _completed;
  bool get hasNextStage => currentStage.nextStageId != null;

  SimulationPrediction? get selectedPrediction {
    if (_selectedPredictionId == null) return null;
    for (final p in currentStage.predictions) {
      if (p.id == _selectedPredictionId) return p;
    }
    return null;
  }

  /// Records a child's prediction and returns deterministic feedback.
  SimulationPrediction? selectPrediction(String predictionId) {
    for (final p in currentStage.predictions) {
      if (p.id == predictionId) {
        _selectedPredictionId = p.id;
        return p;
      }
    }
    return null;
  }

  /// Triggers the deterministic stage action and reveals the stage outcome.
  void performAction() {
    _actionExecuted = true;
  }

  /// Advances to the predefined next stage, or marks simulation completed.
  bool nextStage() {
    final nextId = currentStage.nextStageId;
    if (nextId == null) {
      _completed = true;
      return false;
    }
    final nextIndex = stages.indexWhere((s) => s.id == nextId);
    if (nextIndex < 0) {
      _completed = true;
      return false;
    }
    _currentIndex = nextIndex;
    _selectedPredictionId = null;
    _actionExecuted = false;
    return true;
  }

  void reset() {
    _currentIndex = 0;
    _selectedPredictionId = null;
    _actionExecuted = false;
    _completed = false;
  }
}
