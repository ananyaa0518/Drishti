/// Per-question state returned by the FastAPI quiz service.
enum QuestionStatus {
  unanswered('unanswered'),
  incorrectAttempt('incorrect_attempt'),
  correct('correct'),
  skipped('skipped');

  const QuestionStatus(this.apiValue);
  final String apiValue;

  static QuestionStatus fromApiValue(String value) {
    return QuestionStatus.values.firstWhere(
      (s) => s.apiValue == value,
      orElse: () => QuestionStatus.unanswered,
    );
  }
}

/// Quiz question model supporting both English (en-IN) and Hindi (hi-IN).
class QuizQuestion {
  const QuizQuestion({
    required this.id,
    required this.lessonId,
    required this.spokenText,
    required this.accessibleText,
    required this.options,
    required this.correctAnswer,
    required this.hintSpoken,
    required this.hintAccessible,
    this.explanation,
    this.hiSpokenText,
    this.hiAccessibleText,
    this.hiOptions,
    this.hiCorrectAnswer,
    this.hiHintAccessible,
    this.hiExplanation,
  });

  final String id;
  final String lessonId;
  final String spokenText;
  final String accessibleText;
  final List<String> options;
  final String correctAnswer;
  final String hintSpoken;
  final String hintAccessible;
  final String? explanation;

  // Optional Hindi localization fields
  final String? hiSpokenText;
  final String? hiAccessibleText;
  final List<String>? hiOptions;
  final String? hiCorrectAnswer;
  final String? hiHintAccessible;
  final String? hiExplanation;

  String spokenFor(String lang) =>
      lang == 'hi-IN' && hiSpokenText != null ? hiSpokenText! : spokenText;

  String accessibleFor(String lang) =>
      lang == 'hi-IN' && hiAccessibleText != null
          ? hiAccessibleText!
          : accessibleText;

  List<String> optionsFor(String lang) =>
      lang == 'hi-IN' && hiOptions != null ? hiOptions! : options;

  String correctFor(String lang) =>
      lang == 'hi-IN' && hiCorrectAnswer != null
          ? hiCorrectAnswer!
          : correctAnswer;

  String hintFor(String lang) =>
      lang == 'hi-IN' && hiHintAccessible != null
          ? hiHintAccessible!
          : hintAccessible;

  String explanationFor(String lang) {
    if (lang == 'hi-IN' && hiExplanation != null) return hiExplanation!;
    return explanation ?? accessibleFor(lang);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'lesson_id': lessonId,
        'spoken_text': spokenText,
        'accessible_text': accessibleText,
        'options': options,
        'correct_answer': correctAnswer,
        'hint_spoken': hintSpoken,
        'hint_accessible': hintAccessible,
        'explanation': explanation,
        'hi_spoken_text': hiSpokenText,
        'hi_accessible_text': hiAccessibleText,
        'hi_options': hiOptions,
        'hi_correct_answer': hiCorrectAnswer,
        'hi_hint_accessible': hiHintAccessible,
        'hi_explanation': hiExplanation,
      };

  factory QuizQuestion.fromJson(Map<String, dynamic> json) => QuizQuestion(
        id: json['id'] as String,
        lessonId: json['lesson_id'] as String,
        spokenText: json['spoken_text'] as String,
        accessibleText: json['accessible_text'] as String,
        options: (json['options'] as List<dynamic>).cast<String>(),
        correctAnswer: json['correct_answer'] as String,
        hintSpoken: json['hint_spoken'] as String,
        hintAccessible: json['hint_accessible'] as String,
        explanation: json['explanation'] as String?,
        hiSpokenText: json['hi_spoken_text'] as String?,
        hiAccessibleText: json['hi_accessible_text'] as String?,
        hiOptions: (json['hi_options'] as List<dynamic>?)?.cast<String>(),
        hiCorrectAnswer: json['hi_correct_answer'] as String?,
        hiHintAccessible: json['hi_hint_accessible'] as String?,
        hiExplanation: json['hi_explanation'] as String?,
      );
}

/// Persisted quiz attempt supporting resumable quizzes.
class QuizAttempt {
  const QuizAttempt({
    required this.quizId,
    required this.lessonId,
    required this.attemptNumber,
    required this.questionStates,
    required this.currentIndex,
    required this.score,
    required this.totalQuestions,
    required this.completed,
    this.completedAt,
  });

  final String quizId;
  final String lessonId;
  final int attemptNumber;
  final Map<String, QuestionStatus> questionStates;
  final int currentIndex;
  final int score;
  final int totalQuestions;
  final bool completed;
  final DateTime? completedAt;

  Map<String, dynamic> toJson() => {
        'quiz_id': quizId,
        'lesson_id': lessonId,
        'attempt_number': attemptNumber,
        'question_states':
            questionStates.map((k, v) => MapEntry(k, v.apiValue)),
        'current_index': currentIndex,
        'score': score,
        'total_questions': totalQuestions,
        'completed': completed,
        'completed_at': completedAt?.toUtc().toIso8601String(),
      };

  factory QuizAttempt.fromJson(Map<String, dynamic> json) {
    final rawStates =
        (json['question_states'] as Map<String, dynamic>?) ?? const {};
    return QuizAttempt(
      quizId: json['quiz_id'] as String,
      lessonId: json['lesson_id'] as String,
      attemptNumber: (json['attempt_number'] as num).toInt(),
      questionStates: rawStates.map(
        (k, v) => MapEntry(k, QuestionStatus.fromApiValue(v as String)),
      ),
      currentIndex: (json['current_index'] as num).toInt(),
      score: (json['score'] as num).toInt(),
      totalQuestions: (json['total_questions'] as num).toInt(),
      completed: json['completed'] as bool? ?? false,
      completedAt: json['completed_at'] != null
          ? DateTime.parse(json['completed_at'] as String).toUtc()
          : null,
    );
  }
}

/// Quiz result stored separately from lesson activity completion progress.
class QuizResult {
  const QuizResult({
    required this.id,
    required this.childId,
    required this.lessonId,
    required this.lessonTitle,
    required this.score,
    required this.totalQuestions,
    required this.completedAt,
    this.skippedCount = 0,
  });

  final String id;
  final String childId;
  final String lessonId;
  final String lessonTitle;
  final int score;
  final int totalQuestions;
  final int skippedCount;
  final DateTime completedAt;

  double get accuracy =>
      totalQuestions == 0 ? 0.0 : (score / totalQuestions).clamp(0.0, 1.0);

  Map<String, dynamic> toJson() => {
        'id': id,
        'child_id': childId,
        'lesson_id': lessonId,
        'lesson_title': lessonTitle,
        'score': score,
        'total_questions': totalQuestions,
        'skipped_count': skippedCount,
        'completed_at': completedAt.toUtc().toIso8601String(),
      };

  factory QuizResult.fromJson(Map<String, dynamic> json) => QuizResult(
        id: json['id'] as String,
        childId: json['child_id'] as String,
        lessonId: json['lesson_id'] as String,
        lessonTitle: json['lesson_title'] as String,
        score: (json['score'] as num).toInt(),
        totalQuestions: (json['total_questions'] as num).toInt(),
        skippedCount: (json['skipped_count'] as num?)?.toInt() ?? 0,
        completedAt: DateTime.parse(json['completed_at'] as String).toUtc(),
      );
}
