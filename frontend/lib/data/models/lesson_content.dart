/// A structured section of lesson content separating spoken narration,
/// screen-reader/accessible text, Braille-compatible text, and optional
/// tactile instructions.
class LessonSection {
  const LessonSection({
    required this.id,
    required this.order,
    required this.title,
    required this.spokenContent,
    required this.accessibleText,
    required this.brailleText,
    this.tactileActivity,
  });

  final String id;
  final int order;
  final String title;
  final String spokenContent;
  final String accessibleText;

  /// Plain, structured text formatted for future refreshable Braille display
  /// integration. The app does not generate physical Braille automatically.
  final String brailleText;
  final String? tactileActivity;

  Map<String, dynamic> toJson() => {
        'id': id,
        'order': order,
        'title': title,
        'spoken_content': spokenContent,
        'accessible_text': accessibleText,
        'braille_text': brailleText,
        'tactile_activity': tactileActivity,
      };

  factory LessonSection.fromJson(Map<String, dynamic> json) => LessonSection(
        id: json['id'] as String,
        order: (json['order'] as num).toInt(),
        title: json['title'] as String,
        spokenContent: json['spoken_content'] as String,
        accessibleText: json['accessible_text'] as String,
        brailleText: json['braille_text'] as String,
        tactileActivity: json['tactile_activity'] as String?,
      );
}

/// A deterministic prediction choice inside an Explore-mode simulation stage.
class SimulationPrediction {
  const SimulationPrediction({
    required this.id,
    required this.label,
    required this.isCorrect,
    required this.feedback,
  });

  final String id;
  final String label;
  final bool isCorrect;
  final String feedback;
}

/// A predefined stage in a deterministic local simulation.
class SimulationStage {
  const SimulationStage({
    required this.id,
    required this.order,
    required this.title,
    required this.prompt,
    required this.actionLabel,
    required this.outcomeTitle,
    required this.outcomeExplanation,
    required this.predictions,
    this.nextStageId,
  });

  final String id;
  final int order;
  final String title;
  final String prompt;
  final String actionLabel;
  final String outcomeTitle;
  final String outcomeExplanation;
  final List<SimulationPrediction> predictions;
  final String? nextStageId;
}

/// Complete lesson content bundle used by Listen, Explore, and Read & Touch.
class LessonContent {
  const LessonContent({
    required this.lessonId,
    required this.learningObjectives,
    required this.sections,
    this.simulationStages = const [],
  });

  final String lessonId;
  final List<String> learningObjectives;
  final List<LessonSection> sections;
  final List<SimulationStage> simulationStages;
}
