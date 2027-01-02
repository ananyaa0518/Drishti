import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../data/models/lesson.dart';
import '../../data/repositories/drishti_scope.dart';
import '../../services/learning_audio_controller.dart';
import '../../shared/components/components.dart';
import '../../shared/widgets/accessible_page_scaffold.dart';
import '../../shared/widgets/narration_managed_content.dart';

/// F3 Lesson Introduction: title, explanation, learning objectives, duration,
/// centralized auto-played welcome audio, optional tactile prep, and Start CTA.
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
    await controller.audioController.playLessonNarration(
      sourceKey: 'intro:${lesson.id}',
      spokenText: lesson.spokenText,
      mode: 'intro',
      language: controller.preferredLanguage,
      speechSpeed: controller.accessibility.speechSpeed,
      force: force,
    );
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
              MergeSemantics(
                child: Wrap(
                  spacing: AppConstants.spaceSm,
                  runSpacing: AppConstants.spaceXs,
                  children: [
                    Chip(
                      avatar: const ExcludeSemantics(
                        child: Icon(Icons.schedule, size: 16),
                      ),
                      label: Text('${lesson.estimatedMinutes} minutes'),
                    ),
                    Chip(
                      avatar: const ExcludeSemantics(
                        child: Icon(Icons.school, size: 16),
                      ),
                      label: Text(lesson.classLevel),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.spaceMd),
              NarrationManagedContent(
                controller: controller.audioController,
                mode: 'intro',
                child: Text(lesson.description, style: textTheme.bodyLarge),
              ),
              const SizedBox(height: AppConstants.spaceMd),
              AudioPlayer(
                title: 'Lesson Welcome Audio',
                isPlaying: _isPlaying,
                accessibleSummary: lesson.spokenText,
                onTogglePlay: () {
                  if (_isPlaying) {
                    _audioController?.stop(onlyIfMode: 'intro');
                  } else {
                    _playIntro(lesson, force: true);
                  }
                },
                onRepeat: () => _playIntro(lesson, force: true),
              ),
              if (lesson.learningObjectives.isNotEmpty) ...[
                const SizedBox(height: AppConstants.spaceMd),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppConstants.spaceMd),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            'What You Will Learn',
                            style: textTheme.titleLarge,
                          ),
                        ),
                        const SizedBox(height: AppConstants.spaceSm),
                        for (final obj in lesson.learningObjectives)
                          Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppConstants.spaceXs,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(Icons.check_circle_outline, size: 20),
                                const SizedBox(width: AppConstants.spaceSm),
                                Expanded(
                                  child: Text(obj, style: textTheme.bodyLarge),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
              if (lesson.tactilePromptAccessible != null) ...[
                const SizedBox(height: AppConstants.spaceMd),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppConstants.spaceMd),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.touch_app, size: 22),
                            const SizedBox(width: AppConstants.spaceSm),
                            Expanded(
                              child: Text(
                                'Optional Tactile Preparation',
                                style: textTheme.titleMedium,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppConstants.spaceXs),
                        Text(
                          lesson.tactilePromptAccessible!,
                          style: textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppConstants.spaceLg),
              AccessibleButton(
                label: 'Start Lesson',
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
              const SizedBox(height: AppConstants.spaceSm),
              AccessibleButton(
                label: 'Go to Quiz',
                icon: Icons.quiz,
                outlined: true,
                onPressed: () => context.pushNamed(
                  'quiz',
                  pathParameters: {'lessonId': lesson.id},
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
