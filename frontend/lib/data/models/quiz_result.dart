/// Quiz question model for mock adaptive audio quizzes.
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
  });

  final String id;
  final String lessonId;
  final String spokenText;
  final String accessibleText;
  final List<String> options;
  final String correctAnswer;
  final String hintSpoken;
  final String hintAccessible;

  Map<String, dynamic> toJson() => {
        'id': id,
        'lesson_id': lessonId,
        'spoken_text': spokenText,
        'accessible_text': accessibleText,
        'options': options,
        'correct_answer': correctAnswer,
        'hint_spoken': hintSpoken,
        'hint_accessible': hintAccessible,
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
      );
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
  });

  final String id;
  final String childId;
  final String lessonId;
  final String lessonTitle;
  final int score;
  final int totalQuestions;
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
        'completed_at': completedAt.toUtc().toIso8601String(),
      };

  factory QuizResult.fromJson(Map<String, dynamic> json) => QuizResult(
        id: json['id'] as String,
        childId: json['child_id'] as String,
        lessonId: json['lesson_id'] as String,
        lessonTitle: json['lesson_title'] as String,
        score: (json['score'] as num).toInt(),
        totalQuestions: (json['total_questions'] as num).toInt(),
        completedAt: DateTime.parse(json['completed_at'] as String).toUtc(),
      );
}
