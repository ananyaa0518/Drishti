import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../core/network/drishti_api_client.dart';
import '../../data/models/quiz_result.dart';
import '../../data/repositories/drishti_scope.dart';
import '../../services/learning_audio_controller.dart';
import '../../shared/components/components.dart';
import '../../shared/widgets/accessible_page_scaffold.dart';
import '../../shared/widgets/narration_managed_content.dart';

/// Quiz flow backed exclusively by FastAPI `/api/lessons/{id}/quiz` and
/// `/api/quiz-attempts/*`. Narration is coordinated centrally through
/// [LearningAudioController].
class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key, required this.lessonId});
  final String lessonId;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  bool _loading = true;
  bool _busy = false;
  String? _errorMessage;
  String? _audioNote;
  List<QuizQuestion> _questions = const [];
  String? _attemptId;
  int _currentIndex = 0;
  String? _selectedOption;
  String? _feedbackText;
  bool _isCorrectFeedback = false;
  bool _canRetry = false;
  String? _lastNarratedQuestionId;
  LearningAudioController? _audioController;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _audioController ??= DrishtiScope.of(context).audioController;
    if (_loading && _errorMessage == null) _load();
  }

  @override
  void dispose() {
    _audioController?.stop(onlyIfMode: 'quiz');
    super.dispose();
  }

  Future<void> _narrateQuestion(QuizQuestion question, {bool force = false}) async {
    if (!mounted) return;
    final controller = DrishtiScope.of(context);
    final lang = controller.preferredLanguage;
    final res = await controller.audioController.playLessonNarration(
      sourceKey: 'quiz:${widget.lessonId}:${question.id}',
      spokenText: question.spokenFor(lang),
      mode: 'quiz',
      language: lang,
      speechSpeed: controller.accessibility.speechSpeed,
      force: force,
    );
    if (!mounted || res == null) return;
    if (res.errorMessage != null || !res.playbackStarted) {
      setState(() {
        _audioNote = res.errorMessage ??
            res.note ??
            'Audio narration is currently unavailable.';
      });
    } else if (_audioNote != null) {
      setState(() => _audioNote = null);
    }
  }

  Future<void> _narrateFeedback(String text, {required String keySuffix}) async {
    if (!mounted || text.trim().isEmpty) return;
    final controller = DrishtiScope.of(context);
    final res = await controller.audioController.playLessonNarration(
      sourceKey: 'quiz:${widget.lessonId}:feedback:$keySuffix',
      spokenText: text,
      mode: 'quiz',
      language: controller.preferredLanguage,
      speechSpeed: controller.accessibility.speechSpeed,
      force: true,
    );
    if (!mounted || res == null) return;
    if (res.errorMessage != null || !res.playbackStarted) {
      setState(() {
        _audioNote = res.errorMessage ??
            res.note ??
            'Audio feedback is currently unavailable.';
      });
    } else if (_audioNote != null) {
      setState(() => _audioNote = null);
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      final questions = await DrishtiScope.of(context)
          .quizRepository
          .getQuestionsForLesson(widget.lessonId);
      if (!mounted) return;
      setState(() {
        _questions = questions;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _startQuiz() async {
    setState(() {
      _busy = true;
      _errorMessage = null;
    });
    try {
      final controller = DrishtiScope.of(context);
      final sessionId = await controller.ensureSession(
        lessonId: widget.lessonId,
        learningMode: 'listen',
      );
      final attempt = await controller.quizRepository.startAttempt(
        sessionId: sessionId,
        lessonId: widget.lessonId,
        language: controller.preferredLanguage,
      );
      if (!mounted) return;
      setState(() {
        _attemptId = attempt['id'] as String?;
        _currentIndex = (attempt['current_index'] as num?)?.toInt() ?? 0;
        _selectedOption = null;
        _feedbackText = null;
        _audioNote = null;
        _lastNarratedQuestionId = null;
        _busy = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _busy = false;
      });
    }
  }

  Future<void> _submit({bool skip = false}) async {
    final attemptId = _attemptId;
    if (attemptId == null || _busy) return;
    final question = _questions[_currentIndex];
    setState(() {
      _busy = true;
      _errorMessage = null;
    });
    try {
      final feedback = await DrishtiScope.of(context).quizRepository.submitAnswer(
            attemptId: attemptId,
            questionId: question.id,
            selectedOption: skip ? null : _selectedOption,
            skip: skip,
          );
      final attempt =
          (feedback['attempt'] as Map<String, dynamic>?) ?? const {};
      final states =
          (attempt['question_states'] as Map<String, dynamic>?) ?? const {};
      final allResolved = states.isNotEmpty &&
          states.values.every((v) => v == 'correct' || v == 'skipped');

      if (!mounted) return;
      if (skip && allResolved) {
        await _completeQuiz();
        return;
      }

      final accessibleFeedback = feedback['accessible_text'] as String?;
      final spokenFeedback = (feedback['spoken_text'] as String?)?.trim();
      final narrationText = (spokenFeedback != null && spokenFeedback.isNotEmpty)
          ? spokenFeedback
          : (accessibleFeedback ?? '');

      setState(() {
        _feedbackText = accessibleFeedback;
        _isCorrectFeedback = feedback['is_correct'] as bool? ?? false;
        _canRetry = feedback['can_retry'] as bool? ?? false;
        if (skip) {
          _currentIndex = (attempt['current_index'] as num?)?.toInt() ??
              _currentIndex;
          _selectedOption = null;
          _feedbackText = null;
        }
        _busy = false;
      });

      if (!skip && narrationText.isNotEmpty) {
        _narrateFeedback(
          narrationText,
          keySuffix: '${question.id}:${_isCorrectFeedback ? 'correct' : 'retry'}',
        );
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _busy = false;
      });
    }
  }

  Future<void> _completeQuiz() async {
    final attemptId = _attemptId;
    if (attemptId == null) return;
    final res = await DrishtiScope.of(context)
        .quizRepository
        .completeAttempt(attemptId);
    final attempt = (res['attempt'] as Map<String, dynamic>?) ?? const {};
    final score = (attempt['score'] as num?)?.toInt() ?? 0;
    final total = (attempt['total_questions'] as num?)?.toInt() ?? 0;
    final skipped = (attempt['skipped_count'] as num?)?.toInt() ?? 0;
    if (!mounted) return;
    context.goNamed(
      'quizResult',
      pathParameters: {'lessonId': widget.lessonId},
      queryParameters: {
        'score': '$score',
        'total': '$total',
        'skipped': '$skipped',
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final controller = DrishtiScope.of(context);

    if (_loading) {
      return const AccessiblePageScaffold(
        title: 'Quiz',
        body: LoadingState(message: 'Loading quiz from backend...'),
      );
    }
    if (_errorMessage != null && _questions.isEmpty) {
      return AccessiblePageScaffold(
        title: 'Quiz',
        body: ErrorState(message: _errorMessage!, onRetry: _load),
      );
    }
    if (_questions.isEmpty) {
      return AccessiblePageScaffold(
        title: 'Quiz',
        body: EmptyState(
          title: 'No Quiz Available',
          message: 'No questions were returned by the backend.',
          actionLabel: 'Back to Home',
          onAction: () => context.goNamed('home'),
        ),
      );
    }

    if (_attemptId == null) {
      return AccessiblePageScaffold(
        title: 'Quiz Introduction',
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                '${_questions.length} Questions',
                style: textTheme.headlineMedium,
              ),
            ),
            const SizedBox(height: AppConstants.spaceMd),
            if (_errorMessage != null) ...[
              ErrorState(message: _errorMessage!, onRetry: _startQuiz),
              const SizedBox(height: AppConstants.spaceMd),
            ],
            AccessibleButton(
              label: 'Start Quiz',
              icon: Icons.play_arrow,
              onPressed: _busy ? null : _startQuiz,
            ),
          ],
        ),
      );
    }

    final question = _questions[_currentIndex];
    final isLast = _currentIndex + 1 >= _questions.length;

    if (_lastNarratedQuestionId != question.id) {
      _lastNarratedQuestionId = question.id;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _narrateQuestion(question, force: false);
      });
    }

    return AccessiblePageScaffold(
      title: 'Adaptive Audio Quiz',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DrishtiProgressIndicator(
            label: 'Question ${_currentIndex + 1} of ${_questions.length}',
            value: (_currentIndex + 1) / _questions.length,
            showPercentage: false,
          ),
          const SizedBox(height: AppConstants.spaceMd),
          NarrationManagedContent(
            controller: controller.audioController,
            mode: 'quiz',
            child: Semantics(
              header: true,
              child: Text(
                question.accessibleText,
                style: textTheme.headlineSmall,
              ),
            ),
          ),
          if (_audioNote != null) ...[
            const SizedBox(height: AppConstants.spaceXs),
            Semantics(
              liveRegion: true,
              child: Text(_audioNote!, style: textTheme.bodyMedium),
            ),
          ],
          const SizedBox(height: AppConstants.spaceMd),
          for (final option in question.options) ...[
            AccessibleButton(
              label: _selectedOption == option ? '$option (Selected)' : option,
              selected: _selectedOption == option,
              semanticHint: 'Double tap to select this answer',
              icon: _selectedOption == option
                  ? Icons.radio_button_checked
                  : Icons.radio_button_off,
              outlined: _selectedOption != option,
              onPressed: _isCorrectFeedback || _busy
                  ? null
                  : () => setState(() => _selectedOption = option),
            ),
            const SizedBox(height: AppConstants.spaceSm),
          ],
          if (_feedbackText != null) ...[
            NarrationManagedContent(
              controller: controller.audioController,
              mode: 'quiz',
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppConstants.spaceMd),
                  child: Text(_feedbackText!, style: textTheme.bodyLarge),
                ),
              ),
            ),
            const SizedBox(height: AppConstants.spaceMd),
          ],
          if (_errorMessage != null) ...[
            Text(_errorMessage!, style: textTheme.bodyMedium),
            const SizedBox(height: AppConstants.spaceSm),
          ],
          if (_isCorrectFeedback)
            AccessibleButton(
              label: isLast ? 'Finish Quiz' : 'Next Question',
              icon: Icons.arrow_forward,
              onPressed: _busy
                  ? null
                  : () async {
                      if (isLast) {
                        await _completeQuiz();
                      } else {
                        setState(() {
                          _currentIndex++;
                          _selectedOption = null;
                          _feedbackText = null;
                          _isCorrectFeedback = false;
                          _audioNote = null;
                        });
                      }
                    },
            )
          else if (_canRetry) ...[
            AccessibleButton(
              label: 'Retry Question',
              icon: Icons.replay,
              onPressed: () {
                setState(() {
                  _selectedOption = null;
                  _feedbackText = null;
                  _canRetry = false;
                  _audioNote = null;
                });
                _narrateQuestion(question, force: true);
              },
            ),
            const SizedBox(height: AppConstants.spaceSm),
            AccessibleButton(
              label: 'Skip Question',
              icon: Icons.skip_next,
              outlined: true,
              onPressed: _busy ? null : () => _submit(skip: true),
            ),
          ] else ...[
            AccessibleButton(
              label: 'Submit Answer',
              icon: Icons.check,
              onPressed:
                  _selectedOption == null || _busy ? null : () => _submit(),
            ),
            const SizedBox(height: AppConstants.spaceSm),
            AccessibleButton(
              label: 'Skip Question',
              icon: Icons.skip_next,
              outlined: true,
              onPressed: _busy ? null : () => _submit(skip: true),
            ),
          ],
        ],
      ),
    );
  }
}

class QuizResultScreen extends StatefulWidget {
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
  State<QuizResultScreen> createState() => _QuizResultScreenState();
}

class _QuizResultScreenState extends State<QuizResultScreen> {
  LearningAudioController? _audioController;
  bool _autoPlayed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _audioController ??= DrishtiScope.of(context).audioController;
    if (!_autoPlayed) {
      _autoPlayed = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _narrateResult();
      });
    }
  }

  Future<void> _narrateResult() async {
    final controller = DrishtiScope.of(context);
    final summary = widget.skipped > 0
        ? 'Quiz complete. You scored ${widget.score} out of ${widget.total}, with ${widget.skipped} skipped.'
        : 'Quiz complete. You scored ${widget.score} out of ${widget.total}.';
    await controller.audioController.playLessonNarration(
      sourceKey:
          'quiz_result:${widget.lessonId}:${widget.score}:${widget.total}:${widget.skipped}',
      spokenText: summary,
      mode: 'quiz_result',
      language: controller.preferredLanguage,
      speechSpeed: controller.accessibility.speechSpeed,
      force: false,
    );
  }

  @override
  void dispose() {
    _audioController?.stop(onlyIfMode: 'quiz_result');
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AccessiblePageScaffold(
      title: 'Quiz Result',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ExcludeSemantics(child: Icon(Icons.emoji_events, size: 72)),
          const SizedBox(height: AppConstants.spaceMd),
          Semantics(
            header: true,
            child: Text(
              'Final Score: ${widget.score} / ${widget.total}',
              style: textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
          ),
          if (widget.skipped > 0) ...[
            const SizedBox(height: AppConstants.spaceSm),
            Text(
              'Skipped Questions: ${widget.skipped}',
              style: textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
          ],
          const SizedBox(height: AppConstants.spaceLg),
          AccessibleButton(
            label: 'Retry Quiz',
            icon: Icons.replay,
            onPressed: () => context.goNamed(
              'quiz',
              pathParameters: {'lessonId': widget.lessonId},
            ),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          AccessibleButton(
            label: 'Return to Lesson',
            icon: Icons.menu_book,
            outlined: true,
            onPressed: () => context.goNamed(
              'lessonIntro',
              pathParameters: {'lessonId': widget.lessonId},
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
