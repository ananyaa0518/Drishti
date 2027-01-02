import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../data/models/lesson.dart';
import '../../data/repositories/drishti_scope.dart';
import '../../services/learning_audio_controller.dart';
import '../../shared/components/components.dart';
import '../../shared/widgets/accessible_page_scaffold.dart';
import '../../shared/widgets/narration_managed_content.dart';

/// Simplified audio-first Lesson Introduction shared across all four lessons.
///
/// Underlying lesson data (`learningObjectives`, `tactilePromptAccessible`,
/// `estimatedMinutes`, `spokenText`, `accessibleText`) remains intact in the
/// model and API responses for the AI Tutor and future V2 features.
class LessonIntroScreen extends StatefulWidget {
  const LessonIntroScreen({super.key, required this.lessonId});

  final String lessonId;

  @override
  State<LessonIntroScreen> createState() => _LessonIntroScreenState();
}

class _LessonIntroScreenState extends State<LessonIntroScreen> {
  LearningAudioController? _audioController;
  Future<Lesson?>? _lessonFuture;
  bool _isPlaying = false;
  bool _isPaused = false;
  bool _audioFailed = false;
  String? _audioNote;
  String? _autoPlayedLessonId;

  void _onAudioStateChanged() {
    if (!mounted || _audioController == null) return;
    final playing =
        _audioController!.isPlaying && _audioController!.activeMode == 'intro';
    if (_isPlaying != playing) {
      setState(() => _isPlaying = playing);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = DrishtiScope.of(context);
    final audioCtrl = controller.audioController;
    if (_audioController != audioCtrl) {
      _audioController?.removeListener(_onAudioStateChanged);
      _audioController = audioCtrl;
      _audioController!.addListener(_onAudioStateChanged);
    }
    _lessonFuture ??=
        controller.curriculumRepository.getLessonById(widget.lessonId);
  }

  Future<void> _playIntro(Lesson lesson, {required bool force}) async {
    if (!mounted) return;
    final controller = DrishtiScope.of(context);
    setState(() {
      _isPaused = false;
      _audioFailed = false;
      _audioNote = null;
    });
    final res = await controller.audioController.playLessonNarration(
      sourceKey: 'intro:${lesson.id}',
      spokenText: lesson.spokenText,
      mode: 'intro',
      language: controller.preferredLanguage,
      speechSpeed: controller.accessibility.speechSpeed,
      force: force,
    );
    if (!mounted || res == null) return;
    if (res.errorMessage != null || !res.playbackStarted) {
      setState(() {
        _isPlaying = false;
        _audioFailed = true;
        _audioNote = res.errorMessage ??
            res.note ??
            'Audio narration is currently unavailable.';
      });
    }
  }

  @override
  void dispose() {
    _audioController?.removeListener(_onAudioStateChanged);
    _audioController?.stop(onlyIfMode: 'intro');
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = DrishtiScope.of(context);
    return AccessiblePageScaffold(
      title: 'Lesson Introduction',
      body: FutureBuilder<Lesson?>(
        future: _lessonFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingState(message: 'Loading lesson...');
          }
          if (snapshot.hasError) {
            return const ErrorState(message: 'Could not load this lesson.');
          }
          final lesson = snapshot.data;
          if (lesson == null) {
            return EmptyState(
              title: 'Lesson Not Found',
              message: 'Please return to the lesson list.',
              actionLabel: 'Back to Subjects',
              onAction: () => context.goNamed('subjects'),
            );
          }

          if (_autoPlayedLessonId != lesson.id) {
            _autoPlayedLessonId = lesson.id;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              _playIntro(lesson, force: false);
            });
          }

          final textTheme = Theme.of(context).textTheme;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(lesson.title, style: textTheme.headlineMedium),
              ),
              const SizedBox(height: AppConstants.spaceXs),
              Text(lesson.classLevel, style: textTheme.titleMedium),
              const SizedBox(height: AppConstants.spaceMd),
              NarrationManagedContent(
                controller: controller.audioController,
                mode: 'intro',
                child: Text(lesson.description, style: textTheme.bodyLarge),
              ),
              if (_audioFailed && _audioNote != null) ...[
                const SizedBox(height: AppConstants.spaceSm),
                Semantics(
                  liveRegion: true,
                  child: Text(_audioNote!, style: textTheme.bodyMedium),
                ),
              ],
              const SizedBox(height: AppConstants.spaceMd),
              // Compact inline welcome audio controls (no heading or card wrapper).
              Wrap(
                spacing: AppConstants.spaceSm,
                runSpacing: AppConstants.spaceXs,
                children: [
                  if (_isPlaying) ...[
                    OutlinedButton.icon(
                      onPressed: () async {
                        setState(() => _isPaused = true);
                        await _audioController?.pause();
                      },
                      icon: const ExcludeSemantics(
                        child: Icon(Icons.pause, size: 20),
                      ),
                      label: const Text('Pause'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _playIntro(lesson, force: true),
                      icon: const ExcludeSemantics(
                        child: Icon(Icons.replay, size: 20),
                      ),
                      label: const Text('Replay'),
                    ),
                  ] else if (_isPaused) ...[
                    OutlinedButton.icon(
                      onPressed: () async {
                        setState(() => _isPaused = false);
                        await _audioController?.replay();
                      },
                      icon: const ExcludeSemantics(
                        child: Icon(Icons.play_arrow, size: 20),
                      ),
                      label: const Text('Resume'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _playIntro(lesson, force: true),
                      icon: const ExcludeSemantics(
                        child: Icon(Icons.replay, size: 20),
                      ),
                      label: const Text('Replay'),
                    ),
                  ] else ...[
                    OutlinedButton.icon(
                      onPressed: () => _playIntro(lesson, force: true),
                      icon: const ExcludeSemantics(
                        child: Icon(Icons.replay, size: 20),
                      ),
                      label: const Text('Replay'),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: AppConstants.spaceLg),
              AccessibleButton(
                label: 'Start Learning',
                icon: Icons.play_arrow,
                semanticHint:
                    'Starts ${lesson.title} and opens learning mode selection',
                onPressed: () async {
                  try {
                    await controller.ensureSession(
                      lessonId: lesson.id,
                      learningMode: 'listen',
                    );
                    if (!context.mounted) return;
                    context.pushNamed(
                      'learningMode',
                      pathParameters: {'lessonId': lesson.id},
                    );
                  } catch (_) {
                    if (!context.mounted) return;
                    AccessibleDialog.show(
                      context,
                      title: 'Connection Error',
                      message:
                          'Could not start a learning session. Please check that the Drishti backend is running.',
                    );
                  }
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
