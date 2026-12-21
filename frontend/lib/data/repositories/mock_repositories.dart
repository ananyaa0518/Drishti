import '../../core/accessibility/accessibility_settings.dart';
import '../../core/constants/app_constants.dart';
import '../../core/storage/local_storage_service.dart';
import '../mock/mock_data.dart';
import '../mock/mock_lesson_content.dart';
import '../mock/mock_quiz_data.dart';
import '../models/activity_checkpoint.dart';
import '../models/child_profile.dart';
import '../models/learning_progress.dart';
import '../models/lesson.dart';
import '../models/lesson_content.dart';
import '../models/quiz_result.dart';
import '../models/subject.dart';
import 'drishti_repositories.dart';

/// Mock profile repository backed by [LocalStorageService].
/// Returns `null` from [getActiveProfile] when no local profile has been saved
/// yet so first-time users are routed through onboarding.
class MockProfileRepository implements ProfileRepository {
  MockProfileRepository(this._storage);

  final LocalStorageService _storage;

  @override
  Future<ChildProfile?> getActiveProfile() async {
    final json = await _storage.readJson(AppConstants.keyChildProfile);
    if (json != null) return ChildProfile.fromJson(json);
    return null;
  }

  @override
  Future<ChildProfile> saveProfile(ChildProfile profile) async {
    await _storage.writeJson(AppConstants.keyChildProfile, profile.toJson());
    await _storage.writeString(
      AppConstants.keyLanguage,
      profile.preferredLanguage,
    );
    return profile;
  }

  @override
  Future<String> getPreferredLanguage() async {
    final saved = await _storage.readString(AppConstants.keyLanguage);
    if (saved != null && saved.isNotEmpty) return saved;
    final profile = await getActiveProfile();
    return profile?.preferredLanguage ?? AppConstants.languageEnglish;
  }

  @override
  Future<String> savePreferredLanguage(String languageCode) async {
    await _storage.writeString(AppConstants.keyLanguage, languageCode);
    final profile = await getActiveProfile();
    if (profile != null) {
      await _storage.writeJson(
        AppConstants.keyChildProfile,
        profile.copyWith(preferredLanguage: languageCode).toJson(),
      );
    }
    return languageCode;
  }

  @override
  Future<AccessibilitySettings> getAccessibilitySettings() async {
    final json = await _storage.readJson(AppConstants.keyAccessibilitySettings);
    if (json != null) return AccessibilitySettings.fromJson(json);
    return const AccessibilitySettings();
  }

  @override
  Future<AccessibilitySettings> saveAccessibilitySettings(
    AccessibilitySettings settings,
  ) async {
    await _storage.writeJson(
      AppConstants.keyAccessibilitySettings,
      settings.toJson(),
    );
    return settings;
  }

  @override
  Future<bool> isOnboardingCompleted() async {
    final raw = await _storage.readString(AppConstants.keyOnboardingCompleted);
    return raw == 'true';
  }

  @override
  Future<void> setOnboardingCompleted(bool completed) async {
    await _storage.writeString(
      AppConstants.keyOnboardingCompleted,
      completed ? 'true' : 'false',
    );
  }
}

/// Mock curriculum repository returning local sample subjects and lessons
/// sorted by `displayOrder`.
class MockCurriculumRepository implements CurriculumRepository {
  @override
  Future<List<Subject>> getSubjects({String? language}) async {
    final sorted = List<Subject>.of(MockData.subjects)
      ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
    return List.unmodifiable(sorted);
  }

  @override
  Future<List<Lesson>> getLessonsBySubject(
    String subjectId, {
    String? language,
  }) async {
    final lessons = MockData.lessons
        .where((lesson) => lesson.subjectId == subjectId)
        .toList()
      ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
    return List.unmodifiable(lessons);
  }

  @override
  Future<Lesson?> getLessonById(String lessonId) async {
    for (final lesson in MockData.lessons) {
      if (lesson.id == lessonId) return lesson;
    }
    return null;
  }

  @override
  Future<LessonContent?> getLessonContent(String lessonId) async {
    return MockLessonContentData.byLessonId[lessonId];
  }
}

/// Mock quiz repository storing results in memory and persisting unfinished
/// attempts through [LocalStorageService] so quizzes can be resumed.
class MockQuizRepository implements QuizRepository {
  MockQuizRepository([LocalStorageService? storage])
      : _storage = storage ?? InMemoryLocalStorageService();

  final LocalStorageService _storage;
  final List<QuizResult> _results = List.of(MockData.initialQuizResults);

  String _attemptKey(String lessonId) => 'drishti_quiz_attempt_$lessonId';

  @override
  Future<List<QuizQuestion>> getQuestionsForLesson(String lessonId) async {
    final questions = MockQuizData.byLessonId[lessonId] ?? const [];
    return List.unmodifiable(questions);
  }

  @override
  Future<QuizResult> saveQuizResult(QuizResult result) async {
    _results.add(result);
    return result;
  }

  @override
  Future<List<QuizResult>> getQuizResults(String childId) async {
    return List.unmodifiable(
      _results.where((r) => r.childId == childId).toList(),
    );
  }

  @override
  Future<void> saveAttempt(QuizAttempt attempt) async {
    await _storage.writeJson(_attemptKey(attempt.lessonId), attempt.toJson());
  }

  @override
  Future<QuizAttempt?> getActiveAttempt(String lessonId) async {
    final json = await _storage.readJson(_attemptKey(lessonId));
    if (json == null) return null;
    final attempt = QuizAttempt.fromJson(json);
    return attempt.completed ? null : attempt;
  }

  @override
  Future<void> clearAttempt(String lessonId) async {
    await _storage.remove(_attemptKey(lessonId));
  }
}

/// Mock progress repository keeping activity progress and checkpoints
/// separate from quiz scores.
class MockProgressRepository implements ProgressRepository {
  final List<LearningProgress> _progress = List.of(MockData.initialProgress);
  final Map<String, ActivityCheckpoint> _checkpoints = {};

  @override
  Future<List<LearningProgress>> getProgress(String childId) async {
    return List.unmodifiable(_progress);
  }

  @override
  Future<void> markLessonStatus({
    required String lessonId,
    required String lessonTitle,
    required String status,
  }) async {
    final index = _progress.indexWhere((p) => p.lessonId == lessonId);
    final updated = LearningProgress(
      lessonId: lessonId,
      lessonTitle: lessonTitle,
      completionStatus: status,
      totalAttempts: index >= 0 ? _progress[index].totalAttempts + 1 : 1,
      lastAccessedAt: DateTime.now().toUtc(),
    );
    if (index >= 0) {
      _progress[index] = updated;
    } else {
      _progress.add(updated);
    }
  }

  @override
  Future<void> saveCheckpoint(ActivityCheckpoint checkpoint) async {
    _checkpoints[checkpoint.lessonId] = checkpoint;
  }

  @override
  Future<ActivityCheckpoint?> getCheckpoint(String lessonId) async {
    return _checkpoints[lessonId];
  }
}
