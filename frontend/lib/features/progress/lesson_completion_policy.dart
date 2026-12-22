import '../../data/models/learning_progress.dart';

/// Centralized completion rules for Drishti lessons.
/// Keeps these four states strictly separate:
/// 1. Lesson started
/// 2. Learning mode completed
/// 3. Quiz completed
/// 4. Lesson completed (requires at least one learning mode completed AND quiz completed)
abstract final class LessonCompletionPolicy {
  static double computeProgressPercentage({
    required bool started,
    required List<String> completedModes,
    required bool quizCompleted,
  }) {
    if (!started) return 0.0;
    var score = 0.2; // Started
    if (completedModes.isNotEmpty) score += 0.4; // At least one mode completed
    if (quizCompleted) score += 0.4; // Quiz completed
    return score.clamp(0.0, 1.0);
  }

  static bool isLessonCompleted({
    required List<String> completedModes,
    required bool quizCompleted,
  }) {
    return completedModes.isNotEmpty && quizCompleted;
  }

  static LearningProgress recalculate(LearningProgress progress) {
    final done = isLessonCompleted(
      completedModes: progress.completedModes,
      quizCompleted: progress.quizCompleted,
    );
    final percentage = computeProgressPercentage(
      started: progress.started,
      completedModes: progress.completedModes,
      quizCompleted: progress.quizCompleted,
    );
    final status = done
        ? 'completed'
        : (progress.started ? 'in_progress' : 'not_started');

    return progress.copyWith(
      completionStatus: status,
      progressPercentage: percentage,
    );
  }
}
