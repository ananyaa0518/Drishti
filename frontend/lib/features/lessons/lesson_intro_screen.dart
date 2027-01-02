import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../data/models/lesson.dart';
import '../../data/repositories/drishti_scope.dart';
import '../../services/learning_audio_controller.dart';
import '../../shared/components/components.dart';
import '../../shared/widgets/accessible_page_scaffold.dart';
import 'widgets/lesson_intro_card.dart';

/// Simplified card-based Lesson Introduction shared across all four lessons.
///
/// Auto-narrates `lesson.spokenText` once via [LearningAudioController] while
/// keeping the visible UI focused on the reusable [LessonIntroCard] and the
/// prominent [Start Learning] action.
class LessonIntroScreen extends StatefulWidget {
  const LessonIntroScreen({super.key, required this.lessonId});

  final String lessonId;

  @override
  State<LessonIntroScreen> createState() => _LessonIntroScreenState();
}

class _LessonIntroScreenState extends State<LessonIntroScreen> {
  LearningAudioController? _audioController;
  Future<Lesson?>? _lessonFuture;
  bool _audioFailed = false;
  String? _audioNote;
  String? _autoPlayedLessonId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = DrishtiScope.of(context);
    _audioController = controller.audioController;
    _lessonFuture ??=
        controller.curriculumRepository.getLessonById(widget.lessonId);
  }

  Future<void> _playIntro(Lesson lesson) async {
    if (!mounted) return;
    final controller = DrishtiScope.of(context);
    final res = await controller.audioController.playLessonNarration(
      sourceKey: 'intro:${lesson.id}',
      spokenText: lesson.spokenText,
      mode: 'intro',
      language: controller.preferredLanguage,
      speechSpeed: controller.accessibility.speechSpeed,
      force: false,
    );
    if (!mounted || res == null) return;
    if (res.errorMessage != null || !res.playbackStarted) {
      setState(() {
        _audioFailed = true;
        _audioNote = res.errorMessage ??
            res.note ??
            'Audio narration is currently unavailable.';
      });
    }
  }

  @override
  void dispose() {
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
              _playIntro(lesson);
            });
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LessonIntroCard(
                title: lesson.title,
                classLevel: lesson.classLevel,
              ),
              if (_audioFailed && _audioNote != null) ...[
                const SizedBox(height: AppConstants.spaceSm),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _audioNote!,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ],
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
