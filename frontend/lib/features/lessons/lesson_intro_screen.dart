import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../data/models/lesson.dart';
import '../../data/repositories/drishti_scope.dart';
import '../../shared/components/components.dart';
import '../../shared/widgets/accessible_page_scaffold.dart';

/// F3 Lesson Introduction: title, explanation, learning objectives, duration,
/// audio welcome, optional (never forced) tactile prep, and Start Lesson CTA.
class LessonIntroScreen extends StatefulWidget {
  const LessonIntroScreen({super.key, required this.lessonId});

  final String lessonId;

  @override
  State<LessonIntroScreen> createState() => _LessonIntroScreenState();
}

class _LessonIntroScreenState extends State<LessonIntroScreen> {
  bool _isPlaying = false;

  @override
  Widget build(BuildContext context) {
    final controller = DrishtiScope.of(context);
    return AccessiblePageScaffold(
      title: 'Lesson Introduction',
      body: FutureBuilder<Lesson?>(
        future: controller.curriculumRepository.getLessonById(widget.lessonId),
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
                      avatar: const Icon(Icons.schedule, size: 16),
                      label: Text('${lesson.estimatedMinutes} minutes'),
                    ),
                    Chip(
                      avatar: const Icon(Icons.school, size: 16),
                      label: Text(lesson.classLevel),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppConstants.spaceMd),
              Text(lesson.description, style: textTheme.bodyLarge),
              const SizedBox(height: AppConstants.spaceMd),
              AudioPlayer(
                title: 'Lesson Welcome Audio',
                isPlaying: _isPlaying,
                accessibleSummary: lesson.spokenText,
                onTogglePlay: () {
                  setState(() => _isPlaying = !_isPlaying);
                  if (_isPlaying) {
                    controller.audioService.playSpokenText(
                      lesson.spokenText,
                      language: controller.preferredLanguage,
                    );
                  } else {
                    controller.audioService.stop();
                  }
                },
                onRepeat: () {
                  setState(() => _isPlaying = true);
                  controller.audioService.playSpokenText(
                    lesson.spokenText,
                    language: controller.preferredLanguage,
                  );
                },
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
