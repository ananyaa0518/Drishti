import 'dart:convert';

import '../../core/accessibility/accessibility_settings.dart';
import '../../core/constants/app_constants.dart';
import '../../core/storage/local_storage_service.dart';
import '../../features/progress/lesson_completion_policy.dart';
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

/// Local progress repository backed by [LocalStorageService].
/// Uses [LessonCompletionPolicy] to keep started, mode-completed,
/// quiz-completed, and lesson-completed states strictly separate.
/// Handles missing or corrupted saved JSON gracefully.
class MockProgressRepository implements ProgressRepository {
  MockProgressRepository([LocalStorageService? storage])
      : _storage = storage ?? InMemoryLocalStorageService();

  static const String _progressKey = 'drishti_lesson_progress_v1';
  static const String _checkpointsKey = 'drishti_activity_checkpoints_v1';

  final LocalStorageService _storage;

  Future<List<LearningProgress>> _loadProgress() async {
    try {
      final raw = await _storage.readString(_progressKey);
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(LearningProgress.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveProgress(List<LearningProgress> items) async {
    await _storage.writeString(
      _progressKey,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  Future<Map<String, ActivityCheckpoint>> _loadCheckpoints() async {
    try {
      final raw = await _storage.readString(_checkpointsKey);
      if (raw == null || raw.isEmpty) return {};
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return {};
      final result = <String, ActivityCheckpoint>{};
      for (final entry in decoded.entries) {
        if (entry.value is Map<String, dynamic>) {
          result[entry.key] = ActivityCheckpoint.fromJson(
            entry.value as Map<String, dynamic>,
          );
        }
      }
      return result;
    } catch (_) {
      return {};
    }
  }

  Future<void> _saveCheckpoints(Map<String, ActivityCheckpoint> map) async {
    await _storage.writeString(
      _checkpointsKey,
      jsonEncode(map.map((k, v) => MapEntry(k, v.toJson()))),
    );
  }

  LearningProgress _findOrCreate(
    List<LearningProgress> items,
    String lessonId,
    String lessonTitle,
  ) {
    for (final item in items) {
      if (item.lessonId == lessonId) return item;
    }
    return LearningProgress(
      lessonId: lessonId,
      lessonTitle: lessonTitle,
      completionStatus: 'not_started',
      totalAttempts: 0,
      lastAccessedAt: DateTime.now().toUtc(),
      started: false,
    );
  }

  Future<LearningProgress> _upsert(
    List<LearningProgress> items,
    LearningProgress updated,
  ) async {
    final recalculated = LessonCompletionPolicy.recalculate(updated);
    final idx = items.indexWhere((p) => p.lessonId == recalculated.lessonId);
    if (idx >= 0) {
      items[idx] = recalculated;
    } else {
      items.add(recalculated);
    }
    await _saveProgress(items);
    return recalculated;
  }

  @override
  Future<List<LearningProgress>> getProgress(String childId) async {
    final items = await _loadProgress();
    items.sort((a, b) => b.lastAccessedAt.compareTo(a.lastAccessedAt));
    return List.unmodifiable(items);
  }

  @override
  Future<void> markLessonStatus({
    required String lessonId,
    required String lessonTitle,
    required String status,
  }) async {
    final items = await _loadProgress();
    final existing = _findOrCreate(items, lessonId, lessonTitle);
    final updated = existing.copyWith(
      lessonTitle: lessonTitle,
      started: status != 'not_started',
      completionStatus: status,
      totalAttempts: existing.totalAttempts + 1,
      lastAccessedAt: DateTime.now().toUtc(),
      progressPercentage: status == 'completed'
          ? 1.0
          : (status == 'in_progress'
              ? (existing.progressPercentage < 0.2
                  ? 0.2
                  : existing.progressPercentage)
              : 0.0),
    );
    final idx = items.indexWhere((p) => p.lessonId == lessonId);
    if (idx >= 0) {
      items[idx] = updated;
    } else {
      items.add(updated);
    }
    await _saveProgress(items);
  }

  @override
  Future<LearningProgress> recordLessonStarted({
    required String lessonId,
    required String lessonTitle,
  }) async {
    final items = await _loadProgress();
    final existing = _findOrCreate(items, lessonId, lessonTitle);
    return _upsert(
      items,
      existing.copyWith(
        lessonTitle: lessonTitle,
        started: true,
        totalAttempts: existing.totalAttempts + 1,
        lastAccessedAt: DateTime.now().toUtc(),
      ),
    );
  }

  @override
  Future<LearningProgress> recordModeCompleted({
    required String lessonId,
    required String lessonTitle,
    required String learningMode,
  }) async {
    final items = await _loadProgress();
    final existing = _findOrCreate(items, lessonId, lessonTitle);
    final modes = List<String>.of(existing.completedModes);
    if (!modes.contains(learningMode)) modes.add(learningMode);
    return _upsert(
      items,
      existing.copyWith(
        lessonTitle: lessonTitle,
        started: true,
        completedModes: modes,
        currentLearningMode: learningMode,
        lastAccessedAt: DateTime.now().toUtc(),
      ),
    );
  }

  @override
  Future<LearningProgress> recordQuizCompleted({
    required String lessonId,
    required String lessonTitle,
  }) async {
    final items = await _loadProgress();
    final existing = _findOrCreate(items, lessonId, lessonTitle);
    return _upsert(
      items,
      existing.copyWith(
        lessonTitle: lessonTitle,
        started: true,
        quizCompleted: true,
        lastAccessedAt: DateTime.now().toUtc(),
      ),
    );
  }

  @override
  Future<LearningProgress?> getLatestUnfinishedLesson(String childId) async {
    final items = await getProgress(childId);
    for (final item in items) {
      if (item.started && !item.isCompleted) return item;
    }
    return null;
  }

  @override
  Future<void> saveCheckpoint(ActivityCheckpoint checkpoint) async {
    final map = await _loadCheckpoints();
    map[checkpoint.lessonId] = checkpoint;
    await _saveCheckpoints(map);

    final items = await _loadProgress();
    final existing = _findOrCreate(
      items,
      checkpoint.lessonId,
      checkpoint.lessonId,
    );
    await _upsert(
      items,
      existing.copyWith(
        started: true,
        currentLearningMode: checkpoint.learningMode,
        currentSection: checkpoint.sectionIndex,
        lastAccessedAt: checkpoint.updatedAt,
      ),
    );
  }

  @override
  Future<ActivityCheckpoint?> getCheckpoint(String lessonId) async {
    final map = await _loadCheckpoints();
    return map[lessonId];
  }

  @override
  Future<List<ActivityCheckpoint>> getAllCheckpoints() async {
    final map = await _loadCheckpoints();
    return List.unmodifiable(map.values.toList());
  }
}
