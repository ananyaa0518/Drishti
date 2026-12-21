import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../data/models/lesson.dart';
import '../../data/repositories/drishti_scope.dart';
import '../../shared/components/components.dart';
import '../../shared/widgets/accessible_page_scaffold.dart';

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
          final lesson = snapshot.data;
          if (lesson == null) {
            return const EmptyState(
              title: 'Lesson Not Found',
              message: 'Please return to the lesson list.',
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
              const SizedBox(height: AppConstants.spaceSm),
              Text(lesson.accessibleText, style: textTheme.bodyLarge),
              const SizedBox(height: AppConstants.spaceMd),
              AudioPlayer(
                title: 'Lesson Welcome Audio',
                isPlaying: _isPlaying,
                accessibleSummary: lesson.spokenText,
                onTogglePlay: () {
                  setState(() => _isPlaying = !_isPlaying);
                  if (_isPlaying) {
                    controller.audioService.playSpokenText(lesson.spokenText);
                  } else {
                    controller.audioService.stop();
                  }
                },
                onRepeat: () =>
                    controller.audioService.playSpokenText(lesson.spokenText),
              ),
              if (lesson.tactilePromptAccessible != null) ...[
                const SizedBox(height: AppConstants.spaceMd),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppConstants.spaceMd),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Optional Tactile Prep', style: textTheme.titleMedium),
                        const SizedBox(height: AppConstants.spaceXs),
                        Text(lesson.tactilePromptAccessible!, style: textTheme.bodyMedium),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppConstants.spaceLg),
              AccessibleButton(
                label: 'Choose Learning Mode',
                icon: Icons.play_arrow,
                onPressed: () {
                  controller.progressRepository.markLessonStatus(
                    lessonId: lesson.id,
                    lessonTitle: lesson.title,
                    status: 'in_progress',
                  );
                  context.pushNamed(
                    'learningMode',
                    pathParameters: {'lessonId': lesson.id},
                  );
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
