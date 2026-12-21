import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../data/models/quiz_result.dart';
import '../../data/repositories/drishti_scope.dart';
import '../../shared/components/components.dart';
import '../../shared/widgets/accessible_page_scaffold.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key, required this.lessonId});
  final String lessonId;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  int _currentIndex = 0;
  int _score = 0;
  String? _feedback;

  Future<void> _submitAnswer(
    List<QuizQuestion> questions,
    String answer,
  ) async {
    final question = questions[_currentIndex];
    final correct = answer == question.correctAnswer;
    if (correct) {
      _score++;
      setState(() => _feedback = 'Correct! Great job.');
    } else {
      setState(() => _feedback = 'Not quite. ${question.hintAccessible}');
      return;
    }

    if (_currentIndex + 1 < questions.length) {
      setState(() {
        _currentIndex++;
        _feedback = 'Correct! Here is the next question.';
      });
    } else {
      final controller = DrishtiScope.of(context);
      final childId = controller.activeProfile?.id ?? 'unknown';
      final result = QuizResult(
        id: 'qr-${DateTime.now().millisecondsSinceEpoch}',
        childId: childId,
        lessonId: widget.lessonId,
        lessonTitle: widget.lessonId,
        score: _score,
        totalQuestions: questions.length,
        completedAt: DateTime.now().toUtc(),
      );
      await controller.quizRepository.saveQuizResult(result);
      await controller.progressRepository.markLessonStatus(
        lessonId: widget.lessonId,
        lessonTitle: widget.lessonId,
        status: 'completed',
      );
      if (!mounted) return;
      context.goNamed(
        'quizResult',
        pathParameters: {'lessonId': widget.lessonId},
        queryParameters: {
          'score': '$_score',
          'total': '${questions.length}',
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = DrishtiScope.of(context).quizRepository;
    return AccessiblePageScaffold(
      title: 'Adaptive Audio Quiz',
      body: FutureBuilder<List<QuizQuestion>>(
        future: repo.getQuestionsForLesson(widget.lessonId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingState(message: 'Loading quiz...');
          }
          final questions = snapshot.data ?? const [];
          if (questions.isEmpty) {
            return EmptyState(
              title: 'No Quiz Available',
              message: 'No mock questions are configured for this lesson yet.',
              actionLabel: 'Back to Home',
              onAction: () => context.goNamed('home'),
            );
          }
          final question = questions[_currentIndex];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DrishtiProgressIndicator(
                label: 'Question ${_currentIndex + 1} of ${questions.length}',
                value: (_currentIndex + 1) / questions.length,
              ),
              const SizedBox(height: AppConstants.spaceLg),
              Semantics(
                header: true,
                child: Text(
                  question.accessibleText,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              const SizedBox(height: AppConstants.spaceLg),
              for (final option in question.options) ...[
                AccessibleButton(
                  label: option,
                  outlined: true,
                  onPressed: () => _submitAnswer(questions, option),
                ),
                const SizedBox(height: AppConstants.spaceSm),
              ],
              if (_feedback != null) ...[
                const SizedBox(height: AppConstants.spaceMd),
                Semantics(
                  liveRegion: true,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppConstants.spaceMd),
                      child: Text(
                        _feedback!,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class QuizResultScreen extends StatelessWidget {
  const QuizResultScreen({
    super.key,
    required this.lessonId,
    required this.score,
    required this.total,
  });

  final String lessonId;
  final int score;
  final int total;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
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
              'You scored $score out of $total!',
              style: textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: AppConstants.spaceLg),
          AccessibleButton(
            label: 'View My Progress',
            icon: Icons.insights,
            onPressed: () => context.goNamed('progress'),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          AccessibleButton(
            label: 'Replay Lesson',
            icon: Icons.replay,
            outlined: true,
            onPressed: () => context.goNamed(
              'lessonIntro',
              pathParameters: {'lessonId': lessonId},
            ),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          AccessibleButton(
            label: 'Back to Home',
            icon: Icons.home,
            outlined: true,
            onPressed: () => context.goNamed('home'),
          ),
        ],
      ),
    );
  }
}
