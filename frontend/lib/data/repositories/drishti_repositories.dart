import '../../core/accessibility/accessibility_settings.dart';
import '../models/activity_checkpoint.dart';
import '../models/child_profile.dart';
import '../models/learning_progress.dart';
import '../models/lesson.dart';
import '../models/lesson_content.dart';
import '../models/quiz_result.dart';
import '../models/subject.dart';

/// Repository contracts for Drishti.
/// Mock implementations satisfy these interfaces in Phase 2 and can be
/// replaced by API-backed implementations in a later phase without
/// modifying presentation screens.
abstract class ProfileRepository {
  Future<ChildProfile?> getActiveProfile();
  Future<ChildProfile> saveProfile(ChildProfile profile);
  Future<String> getPreferredLanguage();
  Future<String> savePreferredLanguage(String languageCode);
  Future<AccessibilitySettings> getAccessibilitySettings();
  Future<AccessibilitySettings> saveAccessibilitySettings(
    AccessibilitySettings settings,
  );
  Future<bool> isOnboardingCompleted();
  Future<void> setOnboardingCompleted(bool completed);
}

abstract class CurriculumRepository {
  Future<List<Subject>> getSubjects({String? language});
  Future<List<Lesson>> getLessonsBySubject(String subjectId, {String? language});
  Future<Lesson?> getLessonById(String lessonId);
  Future<LessonContent?> getLessonContent(String lessonId);
}

abstract class QuizRepository {
  Future<List<QuizQuestion>> getQuestionsForLesson(String lessonId);
  Future<QuizResult> saveQuizResult(QuizResult result);
  Future<List<QuizResult>> getQuizResults(String childId);
  Future<void> saveAttempt(QuizAttempt attempt);
  Future<QuizAttempt?> getActiveAttempt(String lessonId);
  Future<void> clearAttempt(String lessonId);
}

abstract class ProgressRepository {
  Future<List<LearningProgress>> getProgress(String childId);
  Future<void> markLessonStatus({
    required String lessonId,
    required String lessonTitle,
    required String status,
  });
  Future<LearningProgress> recordLessonStarted({
    required String lessonId,
    required String lessonTitle,
  });
  Future<LearningProgress> recordModeCompleted({
    required String lessonId,
    required String lessonTitle,
    required String learningMode,
  });
  Future<LearningProgress> recordQuizCompleted({
    required String lessonId,
    required String lessonTitle,
  });
  Future<LearningProgress?> getLatestUnfinishedLesson(String childId);
  Future<void> saveCheckpoint(ActivityCheckpoint checkpoint);
  Future<ActivityCheckpoint?> getCheckpoint(String lessonId);
  Future<List<ActivityCheckpoint>> getAllCheckpoints();
}
