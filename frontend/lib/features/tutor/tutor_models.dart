/// Captures the active learning state when opening the AI Tutor so closing
/// the tutor returns the child to the exact same activity and state.
class TutorContext {
  const TutorContext({
    this.lessonId,
    this.lessonTitle,
    this.learningMode,
    this.sectionIndex,
    this.simulationStageId,
  });

  final String? lessonId;
  final String? lessonTitle;
  final String? learningMode;
  final int? sectionIndex;
  final String? simulationStageId;
}

/// Tutor reply keeping spoken narration and accessible text separate.
class TutorReply {
  const TutorReply({
    required this.spokenText,
    required this.accessibleText,
    required this.language,
    required this.matched,
  });

  final String spokenText;
  final String accessibleText;
  final String language;
  final bool matched;
}

/// Interaction states announced accessibly in the Tutor screen.
enum TutorInteractionState {
  idle('Ready to help'),
  listening('Listening (mock microphone simulation)...'),
  processing('Thinking of a simple explanation...'),
  responding('Here is your answer');

  const TutorInteractionState(this.statusLabel);
  final String statusLabel;
}
