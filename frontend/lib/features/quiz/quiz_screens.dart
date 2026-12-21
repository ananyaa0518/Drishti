import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../data/models/lesson.dart';
import '../../data/models/quiz_result.dart';
import '../../data/repositories/drishti_scope.dart';
import '../../shared/components/components.dart';
import '../../shared/widgets/accessible_page_scaffold.dart';
import 'quiz_engine.dart';

/// F6 Quiz flow screen containing:
/// - Quiz Introduction (with Resume if an unfinished attempt exists)
/// - Accessible single-question screen backed strictly by [QuizEngine]
class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key, required this.lessonId});
  final String lessonId;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  bool _loading = true;
  bool _started = false;
  Lesson? _lesson;
  List<QuizQuestion> _questions = const [];
  QuizAttempt? _savedAttempt;
  QuizEngine? _engine;

  String? _selectedOption;
  QuizSubmissionResult? _submission;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loading) _load();
  }

  Future<void> _load() async {
    final controller = DrishtiScope.of(context);
    final lesson =
        await controller.curriculumRepository.getLessonById(widget.lessonId);
    final questions =
        await controller.quizRepository.getQuestionsForLesson(widget.lessonId);
    final saved =
        await controller.quizRepository.getActiveAttempt(widget.lessonId);
    if (!mounted) return;
    setState(() {
      _lesson = lesson;
      _questions = questions;
      _savedAttempt = saved;
      _loading = false;
    });
  }

  void _startQuiz({bool resume = false}) {
    final language = DrishtiScope.of(context).preferredLanguage;
    setState(() {
      _engine = QuizEngine(
        quizId: 'quiz-${widget.lessonId}',
        lessonId: widget.lessonId,
        questions: _questions,
        language: language,
        attemptNumber: resume ? (_savedAttempt?.attemptNumber ?? 1) : 1,
        restoreFrom: resume ? _savedAttempt : null,
      );
      _started = true;
      _selectedOption = null;
      _submission = null;
    });
  }

  Future<void> _persistAttempt() async {
    final engine = _engine;
    if (engine == null) return;
    await DrishtiScope.of(context).quizRepository.saveAttempt(engine.toAttempt());
  }

  Future<void> _submitAnswer() async {
    final engine = _engine;
    final option = _selectedOption;
    if (engine == null || option == null) return;

    final result = engine.submitAnswer(option);
    setState(() => _submission = result);
    await _persistAttempt();
  }

  void _retryCurrent() {
    setState(() {
      _selectedOption = null;
      _submission = null;
    });
  }

  Future<void> _finishQuiz(QuizEngine engine) async {
    final controller = DrishtiScope.of(context);
    final childId = controller.activeProfile?.id ?? 'local-demo-child-1';
    final lessonTitle = _lesson?.title ?? widget.lessonId;

    await controller.quizRepository.saveAttempt(engine.toAttempt());
    await controller.quizRepository.saveQuizResult(
      QuizResult(
        id: 'qr-${DateTime.now().millisecondsSinceEpoch}',
        childId: childId,
        lessonId: widget.lessonId,
        lessonTitle: lessonTitle,
        score: engine.score,
        totalQuestions: engine.totalQuestions,
        skippedCount: engine.skippedCount,
        completedAt: DateTime.now().toUtc(),
      ),
    );
    await controller.progressRepository.markLessonStatus(
      lessonId: widget.lessonId,
      lessonTitle: lessonTitle,
      status: 'completed',
    );
    if (!mounted) return;
    context.goNamed(
      'quizResult',
      pathParameters: {'lessonId': widget.lessonId},
      queryParameters: {
        'score': '${engine.score}',
        'total': '${engine.totalQuestions}',
        'skipped': '${engine.skippedCount}',
      },
    );
  }

  Future<void> _goNext() async {
    final engine = _engine;
    if (engine == null) return;
    final hasMore = engine.advanceToNextUnresolved();
    await _persistAttempt();
    if (!hasMore) {
      await _finishQuiz(engine);
      return;
    }
    setState(() {
      _selectedOption = null;
      _submission = null;
    });
  }

  Future<void> _skipQuestion() async {
    final engine = _engine;
    if (engine == null) return;
    final hasMore = engine.skipCurrentQuestion();
    await _persistAttempt();
    if (!hasMore) {
      await _finishQuiz(engine);
      return;
    }
    setState(() {
      _selectedOption = null;
      _submission = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = DrishtiScope.of(context);
    final language = controller.preferredLanguage;
    final textTheme = Theme.of(context).textTheme;

    if (_loading) {
      return const AccessiblePageScaffold(
        title: 'Quiz',
        body: LoadingState(message: 'Loading quiz questions...'),
      );
    }

    if (_questions.isEmpty) {
      return AccessiblePageScaffold(
        title: 'Quiz',
        body: EmptyState(
          title: 'No Quiz Available',
          message: 'No questions are configured for this lesson yet.',
          actionLabel: 'Back to Home',
          onAction: () => context.goNamed('home'),
        ),
      );
    }

    // Quiz Introduction Screen
    if (!_started || _engine == null) {
      final lessonTitle = _lesson?.title ?? widget.lessonId;
      return AccessiblePageScaffold(
        title: 'Quiz Introduction',
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text('$lessonTitle Quiz', style: textTheme.headlineMedium),
            ),
            const SizedBox(height: AppConstants.spaceSm),
            Text(
              'Lesson: $lessonTitle • ${_questions.length} questions',
              style: textTheme.titleMedium,
            ),
            const SizedBox(height: AppConstants.spaceMd),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppConstants.spaceMd),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('How This Quiz Works', style: textTheme.titleLarge),
                    const SizedBox(height: AppConstants.spaceXs),
                    Text(
                      '• Each question is worth 1 point.\n'
                      '• If an answer is incorrect, you can retry and still earn 1 point.\n'
                      '• You can skip any question (skipped questions earn 0 points and are not counted as wrong).\n'
                      '• The quiz finishes once every question is answered or skipped.',
                      style: textTheme.bodyLarge,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppConstants.spaceLg),
            if (_savedAttempt != null) ...[
              AccessibleButton(
                label: 'Resume Unfinished Quiz',
                icon: Icons.history,
                onPressed: () => _startQuiz(resume: true),
              ),
              const SizedBox(height: AppConstants.spaceSm),
              AccessibleButton(
                label: 'Start New Quiz',
                icon: Icons.play_arrow,
                outlined: true,
                onPressed: () => _startQuiz(resume: false),
              ),
            ] else
              AccessibleButton(
                label: 'Start Quiz',
                icon: Icons.play_arrow,
                onPressed: () => _startQuiz(resume: false),
              ),
          ],
        ),
      );
    }

    // Active Question Screen
    final engine = _engine!;
    final question = engine.currentQuestion;
    final options = question.optionsFor(language);
    final isCorrectSubmission = _submission?.isCorrect == true;
    final isIncorrectSubmission = _submission != null && !_submission!.isCorrect;

    return AccessiblePageScaffold(
      title: 'Adaptive Audio Quiz',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DrishtiProgressIndicator(
            label:
                'Question ${engine.currentIndex + 1} of ${engine.totalQuestions}',
            value: (engine.currentIndex + 1) / engine.totalQuestions,
          ),
          const SizedBox(height: AppConstants.spaceMd),
          Semantics(
            header: true,
            child: Text(
              question.accessibleFor(language),
              style: textTheme.headlineSmall,
            ),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          AccessibleButton(
            label: 'Read Aloud (Mock Audio)',
            icon: Icons.volume_up,
            outlined: true,
            onPressed: () => controller.audioService.playSpokenText(
              question.spokenFor(language),
              language: language,
            ),
          ),
          const SizedBox(height: AppConstants.spaceMd),
          for (final option in options) ...[
            Semantics(
              button: true,
              selected: _selectedOption == option,
              label: _selectedOption == option
                  ? '$option, selected'
                  : option,
              excludeSemantics: true,
              child: Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                  onTap: isCorrectSubmission
                      ? null
                      : () => setState(() => _selectedOption = option),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: AppConstants.minTouchTarget,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(AppConstants.spaceMd),
                      child: Row(
                        children: [
                          Icon(
                            _selectedOption == option
                                ? Icons.radio_button_checked
                                : Icons.radio_button_off,
                            size: 26,
                          ),
                          const SizedBox(width: AppConstants.spaceSm),
                          Expanded(
                            child: Text(option, style: textTheme.bodyLarge),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppConstants.spaceSm),
          ],
          if (_submission != null) ...[
            const SizedBox(height: AppConstants.spaceSm),
            Semantics(
              liveRegion: true,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppConstants.spaceMd),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        isCorrectSubmission
                            ? Icons.check_circle
                            : Icons.lightbulb_outline,
                        size: 24,
                      ),
                      const SizedBox(width: AppConstants.spaceSm),
                      Expanded(
                        child: Text(
                          _submission!.feedbackMessage,
                          style: textTheme.bodyLarge,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: AppConstants.spaceLg),
          if (isCorrectSubmission)
            AccessibleButton(
              label: 'Next Question',
              icon: Icons.arrow_forward,
              onPressed: _goNext,
            )
          else if (isIncorrectSubmission) ...[
            AccessibleButton(
              label: 'Retry Question',
              icon: Icons.replay,
              onPressed: _retryCurrent,
            ),
            const SizedBox(height: AppConstants.spaceSm),
            AccessibleButton(
              label: 'Skip Question',
              icon: Icons.skip_next,
              outlined: true,
              onPressed: _skipQuestion,
            ),
          ] else ...[
            AccessibleButton(
              label: 'Submit Answer',
              icon: Icons.check,
              onPressed: _selectedOption != null ? _submitAnswer : null,
            ),
            const SizedBox(height: AppConstants.spaceSm),
            AccessibleButton(
              label: 'Skip Question',
              icon: Icons.skip_next,
              outlined: true,
              onPressed: _skipQuestion,
            ),
          ],
        ],
      ),
    );
  }
}

/// F6 Quiz Results Screen showing total score, total questions, correct
/// answers, and skipped questions (never labeled as incorrect attempts).
class QuizResultScreen extends StatelessWidget {
  const QuizResultScreen({
    super.key,
    required this.lessonId,
    required this.score,
    required this.total,
    this.skipped = 0,
  });

  final String lessonId;
  final int score;
  final int total;
  final int skipped;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final message = score == total && total > 0
        ? 'Amazing work! You answered every question correctly!'
        : 'Great effort! Every try helps you learn and grow.';

    return AccessiblePageScaffold(
      title: 'Quiz Result',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.emoji_events, size: 72),
          const SizedBox(height: AppConstants.spaceMd),
          Semantics(
            header: true,
            child: Text(
              'Final Score: $score / $total',
              style: textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          Text(
            message,
            style: textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppConstants.spaceMd),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppConstants.spaceMd),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _StatRow(label: 'Total Questions', value: '$total'),
                  _StatRow(label: 'Correct Answers', value: '$score'),
                  _StatRow(label: 'Skipped Questions', value: '$skipped'),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppConstants.spaceLg),
          AccessibleButton(
            label: 'Retry Quiz',
            icon: Icons.replay,
            onPressed: () => context.goNamed(
              'quiz',
              pathParameters: {'lessonId': lessonId},
            ),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          AccessibleButton(
            label: 'Return to Lesson',
            icon: Icons.menu_book,
            outlined: true,
            onPressed: () => context.goNamed(
              'lessonIntro',
              pathParameters: {'lessonId': lessonId},
            ),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          AccessibleButton(
            label: 'View My Progress',
            icon: Icons.insights,
            outlined: true,
            onPressed: () => context.goNamed('progress'),
          ),
        ],
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppConstants.spaceXs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyLarge),
          Text(value, style: Theme.of(context).textTheme.titleLarge),
        ],
      ),
    );
  }
}
