import '../../core/constants/app_constants.dart';
import '../../core/network/drishti_api_client.dart';
import '../models/activity_checkpoint.dart';
import '../models/learning_progress.dart';
import '../models/lesson.dart';
import '../models/lesson_content.dart';
import '../models/quiz_result.dart';
import '../models/subject.dart';
import 'drishti_repositories.dart';

/// API-backed curriculum repository mapped to `/api/subjects`,
/// `/api/lessons/{subject_id}`, and `/api/lesson/{lesson_id}`.
class ApiCurriculumRepository implements CurriculumRepository {
  ApiCurriculumRepository(this._client);

  final DrishtiApiClient _client;

  @override
  Future<List<Subject>> getSubjects({String? language}) async {
    final json = await _client.getJson('/api/subjects');
    final rawList = (json['subjects'] as List<dynamic>?) ?? const [];
    return rawList
        .whereType<Map<String, dynamic>>()
        .map(Subject.fromJson)
        .toList();
  }

  @override
  Future<List<Lesson>> getLessonsBySubject(
    String subjectId, {
    String? language,
  }) async {
    final lang = language ?? AppConstants.languageEnglish;
    final json = await _client.getJson(
      '/api/lessons/$subjectId',
      queryParameters: {'language': lang},
    );
    final rawList = (json['lessons'] as List<dynamic>?) ?? const [];
    return rawList.whereType<Map<String, dynamic>>().map((item) {
      return Lesson(
        id: item['id'] as String,
        subjectId: item['subject_id'] as String? ?? subjectId,
        title: item['title'] as String,
        description: item['description'] as String? ?? '',
        classLevel: item['class_level'] as String? ?? 'Class 3',
        language: lang,
        estimatedMinutes: (item['estimated_minutes'] as num?)?.toInt() ?? 10,
        spokenText: item['spoken_text'] as String? ?? item['title'] as String,
        accessibleText:
            item['accessible_text'] as String? ?? item['description'] as String? ?? '',
        displayOrder: (item['display_order'] as num?)?.toInt() ?? 0,
        supportedLanguages:
            (item['supported_languages'] as List<dynamic>?)?.cast<String>() ??
                const ['en-IN', 'hi-IN'],
      );
    }).toList();
  }

  @override
  Future<Lesson?> getLessonById(String lessonId) async {
    try {
      final json = await _client.getJson('/api/lesson/$lessonId');
      final item = json['lesson'] as Map<String, dynamic>?;
      if (item == null) return null;
      return Lesson(
        id: item['id'] as String,
        subjectId: item['subject_id'] as String,
        title: item['title'] as String,
        description: item['description'] as String? ?? '',
        classLevel: item['class_level'] as String? ?? 'Class 3',
        language: AppConstants.languageEnglish,
        estimatedMinutes: (item['estimated_minutes'] as num?)?.toInt() ?? 10,
        spokenText: item['spoken_text'] as String? ?? item['title'] as String,
        accessibleText: item['accessible_text'] as String? ?? '',
        learningObjectives:
            (item['learning_objectives'] as List<dynamic>?)?.cast<String>() ??
                const [],
        displayOrder: (item['display_order'] as num?)?.toInt() ?? 0,
        supportedLanguages:
            (item['supported_languages'] as List<dynamic>?)?.cast<String>() ??
                const ['en-IN', 'hi-IN'],
        tactilePromptSpoken: item['tactile_prep_spoken'] as String?,
        tactilePromptAccessible: item['tactile_prep_accessible'] as String?,
        availableModes: (item['available_modes'] as List<dynamic>?)
                ?.map((e) => LearningMode.fromApiValue(e as String))
                .toList() ??
            const [
              LearningMode.listen,
              LearningMode.explore,
              LearningMode.readTouch,
            ],
      );
    } on ApiException catch (e) {
      if (e.statusCode == 404) return null;
      rethrow;
    }
  }

  @override
  Future<LessonContent?> getLessonContent(String lessonId) async {
    try {
      final json = await _client.getJson('/api/lesson/$lessonId');
      final item = json['lesson'] as Map<String, dynamic>?;
      if (item == null) return null;
      final rawSections = (item['sections'] as List<dynamic>?) ?? const [];
      final sections = rawSections
          .whereType<Map<String, dynamic>>()
          .map(
            (s) => LessonSection(
              id: s['id'] as String,
              order: (s['order'] as num).toInt(),
              title: s['title'] as String,
              spokenContent: s['spoken_text'] as String,
              accessibleText: s['accessible_text'] as String,
              brailleText: s['braille_text'] as String,
              tactileActivity: s['tactile_activity'] as String?,
            ),
          )
          .toList();
      return LessonContent(
        lessonId: item['id'] as String,
        learningObjectives:
            (item['learning_objectives'] as List<dynamic>?)?.cast<String>() ??
                const [],
        sections: sections,
      );
    } on ApiException catch (e) {
      if (e.statusCode == 404) return null;
      rethrow;
    }
  }
}

/// API-backed session repository mapped to `/api/sessions*`.
class ApiSessionRepository {
  ApiSessionRepository(this._client);

  final DrishtiApiClient _client;

  Future<Map<String, dynamic>> createSession({
    required String lessonId,
    String learningMode = 'listen',
    String language = AppConstants.languageEnglish,
  }) async {
    final json = await _client.postJson(
      '/api/sessions',
      body: {
        'lesson_id': lessonId,
        'learning_mode': learningMode,
        'language': language,
      },
    );
    return (json['session'] as Map<String, dynamic>?) ?? const {};
  }

  Future<Map<String, dynamic>> getSession(String sessionId) async {
    final json = await _client.getJson('/api/sessions/$sessionId');
    return (json['session'] as Map<String, dynamic>?) ?? const {};
  }

  Future<Map<String, dynamic>> saveCheckpoint({
    required String sessionId,
    required String learningMode,
    required int sectionIndex,
    String? simulationStageId,
    bool completed = false,
  }) async {
    return _client.postJson(
      '/api/sessions/$sessionId/checkpoints',
      body: {
        'learning_mode': learningMode,
        'section_index': sectionIndex,
        'simulation_stage_id': simulationStageId,
        'completed': completed,
      },
    );
  }

  Future<Map<String, dynamic>> completeMode({
    required String sessionId,
    required String mode,
  }) async {
    return _client.postJson('/api/sessions/$sessionId/modes/$mode/complete');
  }
}

/// API-backed simulation repository mapped to
/// `/api/sessions/{session_id}/simulations/{lesson_id}*`.
class ApiSimulationRepository {
  ApiSimulationRepository(this._client);

  final DrishtiApiClient _client;

  Future<Map<String, dynamic>> getState({
    required String sessionId,
    required String lessonId,
  }) async {
    final json = await _client.getJson(
      '/api/sessions/$sessionId/simulations/$lessonId',
    );
    return (json['simulation'] as Map<String, dynamic>?) ?? const {};
  }

  Future<Map<String, dynamic>> applyAction({
    required String sessionId,
    required String lessonId,
    required String action,
    String? predictionId,
  }) async {
    final json = await _client.postJson(
      '/api/sessions/$sessionId/simulations/$lessonId/actions',
      body: {
        'action': action,
        'prediction_id': ?predictionId,
      },
    );
    return (json['result'] as Map<String, dynamic>?) ?? const {};
  }
}

/// API-backed AI Tutor repository mapped to `/api/tutor/*` and
/// `/api/sessions/{session_id}/tutor/messages`.
class ApiTutorRepository {
  ApiTutorRepository(this._client);

  final DrishtiApiClient _client;

  Future<List<String>> getSuggestions({
    required String lessonId,
    String language = AppConstants.languageEnglish,
  }) async {
    final json = await _client.getJson(
      '/api/tutor/suggestions/$lessonId',
      queryParameters: {'language': language},
    );
    return (json['suggestions'] as List<dynamic>?)?.cast<String>() ?? const [];
  }

  Future<Map<String, dynamic>> ask({
    required String sessionId,
    required String messageText,
    String language = AppConstants.languageEnglish,
  }) async {
    final json = await _client.postJson(
      '/api/sessions/$sessionId/tutor/messages',
      body: {
        'message_text': messageText,
        'language': language,
      },
    );
    return (json['reply'] as Map<String, dynamic>?) ?? const {};
  }

  Future<List<Map<String, dynamic>>> getHistory(String sessionId) async {
    final json =
        await _client.getJson('/api/sessions/$sessionId/tutor/messages');
    final history = json['history'] as Map<String, dynamic>?;
    final messages = (history?['messages'] as List<dynamic>?) ?? const [];
    return messages.whereType<Map<String, dynamic>>().toList();
  }
}

/// API-backed voice repository mapped to `/api/voice/transcribe` and
/// `/api/voice/synthesize`.

class ApiVoiceRepository {
  ApiVoiceRepository(this._client);

  final DrishtiApiClient _client;

  Future<Map<String, dynamic>> transcribe({
    String? audioBase64,
    String? filename,
    String language = AppConstants.languageEnglish,
  }) async {
    final json = await _client.postJson(
      '/api/voice/transcribe',
      body: {
        'audio_base64': ?audioBase64,
        'filename': ?filename,
        'language': language,
      },
    );
    return (json['result'] as Map<String, dynamic>?) ?? const {};
  }

  Future<Map<String, dynamic>> synthesize({
    required String spokenText,
    String language = AppConstants.languageEnglish,
    double speechSpeed = 1.0,
  }) async {
    final json = await _client.postJson(
      '/api/voice/synthesize',
      body: {
        'spoken_text': spokenText,
        'language': language,
        'speech_speed': speechSpeed,
      },
    );
    return (json['result'] as Map<String, dynamic>?) ?? const {};
  }

  /// Sends recorded audio through the complete STT → Tutor → TTS pipeline.
  Future<Map<String, dynamic>> askWithVoice({
    required String sessionId,
    required String audioBase64,
    String? filename,
    String language = AppConstants.languageEnglish,
  }) async {
    final json = await _client.postJson(
      '/api/voice/ask',
      body: {
        'session_id': sessionId,
        'audio_base64': audioBase64,
        'filename': ?filename,
        'language': language,
      },
      requestTimeout: const Duration(seconds: 120),
    );

    return json;
  }
}

/// API-backed quiz repository mapped to `/api/lessons/{lesson_id}/quiz` and
/// `/api/quiz-attempts/*`. Keeps backend answer evaluation server-side.
class ApiQuizRepository implements QuizRepository {
  ApiQuizRepository(this._client);

  final DrishtiApiClient _client;

  @override
  Future<List<QuizQuestion>> getQuestionsForLesson(String lessonId) async {
    final json = await _client.getJson('/api/lessons/$lessonId/quiz');
    final quiz = json['quiz'] as Map<String, dynamic>?;
    final raw = (quiz?['questions'] as List<dynamic>?) ?? const [];
    return raw.whereType<Map<String, dynamic>>().map((q) {
      return QuizQuestion(
        id: q['id'] as String,
        lessonId: q['lesson_id'] as String? ?? lessonId,
        spokenText: q['spoken_text'] as String,
        accessibleText: q['accessible_text'] as String,
        options: (q['options'] as List<dynamic>).cast<String>(),
        // Correct answer is intentionally never sent by the backend.
        correctAnswer: '',
        hintSpoken: '',
        hintAccessible: '',
      );
    }).toList();
  }

  Future<Map<String, dynamic>> startAttempt({
    required String sessionId,
    required String lessonId,
    String language = AppConstants.languageEnglish,
  }) async {
    final json = await _client.postJson(
      '/api/sessions/$sessionId/quizzes/$lessonId/attempts',
      queryParameters: {'language': language},
    );
    return (json['attempt'] as Map<String, dynamic>?) ?? const {};
  }

  Future<Map<String, dynamic>> submitAnswer({
    required String attemptId,
    required String questionId,
    String? selectedOption,
    bool skip = false,
  }) async {
    final json = await _client.postJson(
      '/api/quiz-attempts/$attemptId/answers',
      body: {
        'question_id': questionId,
        'selected_option': ?selectedOption,
        'skip': skip,
      },
    );
    return (json['feedback'] as Map<String, dynamic>?) ?? const {};
  }

  Future<Map<String, dynamic>> completeAttempt(String attemptId) async {
    return _client.postJson('/api/quiz-attempts/$attemptId/complete');
  }

  @override
  Future<QuizResult> saveQuizResult(QuizResult result) async => result;

  @override
  Future<List<QuizResult>> getQuizResults(String childId) async {
    final json = await _client.getJson('/api/progress');
    final progress = json['progress'] as Map<String, dynamic>?;
    final raw = (progress?['quiz_results'] as List<dynamic>?) ?? const [];
    return raw.whereType<Map<String, dynamic>>().map((r) {
      return QuizResult(
        id: r['attempt_id'] as String,
        childId: childId,
        lessonId: r['lesson_id'] as String,
        lessonTitle: r['lesson_id'] as String,
        score: (r['score'] as num).toInt(),
        totalQuestions: (r['total_questions'] as num).toInt(),
        skippedCount: (r['skipped_count'] as num?)?.toInt() ?? 0,
        completedAt: DateTime.parse(r['completed_at'] as String).toUtc(),
      );
    }).toList();
  }

  @override
  Future<void> saveAttempt(QuizAttempt attempt) async {}

  @override
  Future<QuizAttempt?> getActiveAttempt(String lessonId) async => null;

  @override
  Future<void> clearAttempt(String lessonId) async {}
}

/// API-backed progress repository mapped to `/api/progress`.
class ApiProgressRepository implements ProgressRepository {
  ApiProgressRepository(this._client);

  final DrishtiApiClient _client;

  @override
  Future<List<LearningProgress>> getProgress(String childId) async {
    final json = await _client.getJson('/api/progress');
    final progress = json['progress'] as Map<String, dynamic>?;
    final raw = (progress?['lessons'] as List<dynamic>?) ?? const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(LearningProgress.fromJson)
        .toList();
  }

  @override
  Future<LearningProgress?> getLatestUnfinishedLesson(String childId) async {
    final all = await getProgress(childId);
    for (final p in all) {
      if (p.started && !p.isCompleted) return p;
    }
    return null;
  }

  @override
  Future<void> markLessonStatus({
    required String lessonId,
    required String lessonTitle,
    required String status,
  }) async {}

  @override
  Future<LearningProgress> recordLessonStarted({
    required String lessonId,
    required String lessonTitle,
  }) async {
    return LearningProgress(
      lessonId: lessonId,
      lessonTitle: lessonTitle,
      completionStatus: 'in_progress',
      totalAttempts: 1,
      lastAccessedAt: DateTime.now().toUtc(),
      started: true,
      progressPercentage: 0.2,
    );
  }

  @override
  Future<LearningProgress> recordModeCompleted({
    required String lessonId,
    required String lessonTitle,
    required String learningMode,
  }) async {
    return LearningProgress(
      lessonId: lessonId,
      lessonTitle: lessonTitle,
      completionStatus: 'in_progress',
      totalAttempts: 1,
      lastAccessedAt: DateTime.now().toUtc(),
      started: true,
      completedModes: [learningMode],
      currentLearningMode: learningMode,
      progressPercentage: 0.6,
    );
  }

  @override
  Future<LearningProgress> recordQuizCompleted({
    required String lessonId,
    required String lessonTitle,
  }) async {
    return LearningProgress(
      lessonId: lessonId,
      lessonTitle: lessonTitle,
      completionStatus: 'in_progress',
      totalAttempts: 1,
      lastAccessedAt: DateTime.now().toUtc(),
      started: true,
      quizCompleted: true,
      progressPercentage: 0.6,
    );
  }

  @override
  Future<void> saveCheckpoint(ActivityCheckpoint checkpoint) async {}

  @override
  Future<ActivityCheckpoint?> getCheckpoint(String lessonId) async => null;

  @override
  Future<List<ActivityCheckpoint>> getAllCheckpoints() async => const [];
}
