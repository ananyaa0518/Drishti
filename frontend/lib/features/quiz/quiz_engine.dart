import '../../core/constants/app_constants.dart';
import '../../data/models/quiz_result.dart';

/// Deterministic feedback returned by [QuizEngine.submitAnswer].
class QuizSubmissionResult {
  const QuizSubmissionResult({
    required this.isCorrect,
    required this.feedbackMessage,
    required this.canRetry,
  });

  final bool isCorrect;
  final String feedbackMessage;
  final bool canRetry;
}

/// Pure, deterministic quiz scoring and state engine.
/// Enforces all F6 rules outside UI widgets:
/// - Every question is worth exactly 1 point.
/// - Correct answer (first try or after retry) earns 1 point.
/// - Incorrect answer does not deduct points and does not reveal the answer.
/// - Skipped question earns 0 points and is tracked separately from incorrect.
/// - Quiz finishes only when every question is answered (`correct`) or `skipped`.
class QuizEngine {
  QuizEngine({
    required this.quizId,
    required this.lessonId,
    required this.questions,
    this.attemptNumber = 1,
    this.language = AppConstants.languageEnglish,
    QuizAttempt? restoreFrom,
  }) : assert(questions.isNotEmpty, 'Quiz must have at least one question') {
    for (final q in questions) {
      _states[q.id] =
          restoreFrom?.questionStates[q.id] ?? QuestionStatus.unanswered;
    }
    if (restoreFrom != null) {
      _currentIndex = restoreFrom.currentIndex.clamp(0, questions.length - 1);
      _completed = restoreFrom.completed;
      _completedAt = restoreFrom.completedAt;
    }
  }

  final String quizId;
  final String lessonId;
  final List<QuizQuestion> questions;
  final int attemptNumber;
  final String language;

  final Map<String, QuestionStatus> _states = {};
  int _currentIndex = 0;
  bool _completed = false;
  DateTime? _completedAt;

  int get currentIndex => _currentIndex;
  int get totalQuestions => questions.length;
  QuizQuestion get currentQuestion => questions[_currentIndex];
  QuestionStatus get currentStatus =>
      _states[currentQuestion.id] ?? QuestionStatus.unanswered;
  bool get isCompleted => _completed;
  Map<String, QuestionStatus> get questionStates => Map.unmodifiable(_states);

  /// Final score computed strictly from questions marked [QuestionStatus.correct].
  int get score =>
      _states.values.where((s) => s == QuestionStatus.correct).length;

  int get correctCount => score;

  int get skippedCount =>
      _states.values.where((s) => s == QuestionStatus.skipped).length;

  bool get allQuestionsResolved => _states.values.every(
        (s) => s == QuestionStatus.correct || s == QuestionStatus.skipped,
      );

  QuizSubmissionResult submitAnswer(String selectedOption) {
    final question = currentQuestion;
    final expected = question.correctFor(language);
    final isCorrect = selectedOption == expected;

    if (isCorrect) {
      _states[question.id] = QuestionStatus.correct;
      return QuizSubmissionResult(
        isCorrect: true,
        feedbackMessage: language == AppConstants.languageHindi
            ? 'शाबाश! बिल्कुल सही उत्तर। ${question.explanationFor(language)}'
            : 'Great job! That is correct. ${question.explanationFor(language)}',
        canRetry: false,
      );
    }

    _states[question.id] = QuestionStatus.incorrectAttempt;
    // Never reveal the correct answer on an incorrect attempt before completion.
    return QuizSubmissionResult(
      isCorrect: false,
      feedbackMessage: language == AppConstants.languageHindi
          ? 'अच्छा प्रयास! यह सही उत्तर नहीं है। संकेत: ${question.hintFor(language)}'
          : 'Good try! That is not quite right yet. Hint: ${question.hintFor(language)}',
      canRetry: true,
    );
  }

  /// Skips the current question (0 points) and advances to the next unresolved
  /// question, or completes the quiz if all questions are resolved.
  bool skipCurrentQuestion() {
    _states[currentQuestion.id] = QuestionStatus.skipped;
    return advanceToNextUnresolved();
  }

  /// Advances to the next question that is not yet `correct` or `skipped`.
  /// Returns `true` if another question remains, `false` if the quiz finishes.
  bool advanceToNextUnresolved() {
    if (allQuestionsResolved) {
      _completed = true;
      _completedAt = DateTime.now().toUtc();
      return false;
    }

    for (var i = _currentIndex + 1; i < questions.length; i++) {
      final st = _states[questions[i].id];
      if (st != QuestionStatus.correct && st != QuestionStatus.skipped) {
        _currentIndex = i;
        return true;
      }
    }
    for (var i = 0; i < _currentIndex; i++) {
      final st = _states[questions[i].id];
      if (st != QuestionStatus.correct && st != QuestionStatus.skipped) {
        _currentIndex = i;
        return true;
      }
    }
    _completed = true;
    _completedAt = DateTime.now().toUtc();
    return false;
  }

  QuizAttempt toAttempt() => QuizAttempt(
        quizId: quizId,
        lessonId: lessonId,
        attemptNumber: attemptNumber,
        questionStates: Map.of(_states),
        currentIndex: _currentIndex,
        score: score,
        totalQuestions: totalQuestions,
        completed: _completed,
        completedAt: _completedAt,
      );
}
