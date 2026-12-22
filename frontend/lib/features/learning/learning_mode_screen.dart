import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../data/models/activity_checkpoint.dart';
import '../../data/models/lesson.dart';
import '../../data/repositories/drishti_scope.dart';
import '../../shared/components/components.dart';
import '../../shared/widgets/accessible_page_scaffold.dart';

/// F4 Learning Mode Selection screen showing Listen, Explore, and Read & Touch
/// as accessible large cards, plus a Resume card when a local checkpoint exists.
class LearningModeScreen extends StatelessWidget {
  const LearningModeScreen({super.key, required this.lessonId});

  final String lessonId;

  Future<({Lesson? lesson, ActivityCheckpoint? checkpoint})> _load(
    BuildContext context,
  ) async {
    final controller = DrishtiScope.of(context);
    final lesson =
        await controller.curriculumRepository.getLessonById(lessonId);
    final checkpoint =
        await controller.progressRepository.getCheckpoint(lessonId);
    return (lesson: lesson, checkpoint: checkpoint);
  }

  String _routeForMode(String apiValue) {
    return switch (apiValue) {
      'explore' => 'explore',
      'read_touch' => 'readTouch',
      _ => 'listen',
    };
  }

  String _labelForMode(String apiValue) {
    return switch (apiValue) {
      'explore' => 'Explore',
      'read_touch' => 'Read & Touch',
      _ => 'Listen',
    };
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AccessiblePageScaffold(
      title: 'Choose Learning Mode',
      body: FutureBuilder(
        future: _load(context),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingState(message: 'Loading learning modes...');
          }
          final lesson = snapshot.data?.lesson;
          final checkpoint = snapshot.data?.checkpoint;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (lesson != null) ...[
                Semantics(
                  header: true,
                  child: Text(lesson.title, style: textTheme.headlineMedium),
                ),
                const SizedBox(height: AppConstants.spaceXs),
              ],
              Text(
                'Choose how you would like to learn. You can switch modes anytime without losing your place.',
                style: textTheme.bodyLarge,
              ),
              if (checkpoint != null) ...[
                const SizedBox(height: AppConstants.spaceMd),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppConstants.spaceMd),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.history, size: 24),
                            const SizedBox(width: AppConstants.spaceSm),
                            Expanded(
                              child: Text(
                                'Resume ${_labelForMode(checkpoint.learningMode)}',
                                style: textTheme.titleLarge,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppConstants.spaceXs),
                        Text(
                          checkpoint.simulationStageId != null
                              ? 'Saved stage: ${checkpoint.simulationStageId}'
                              : 'Saved section: ${checkpoint.sectionIndex + 1}',
                          style: textTheme.bodyMedium,
                        ),
                        const SizedBox(height: AppConstants.spaceSm),
                        AccessibleButton(
                          label: 'Resume Activity',
                          icon: Icons.play_arrow,
                          onPressed: () => context.pushNamed(
                            _routeForMode(checkpoint.learningMode),
                            pathParameters: {'lessonId': lessonId},
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppConstants.spaceLg),
              _ModeCard(
                title: 'Listen',
                description:
                    'Step-by-step spoken narration with play, pause, replay, and speed controls.',
                icon: Icons.headphones,
                onTap: () => context.pushNamed(
                  'listen',
                  pathParameters: {'lessonId': lessonId},
                ),
              ),
              const SizedBox(height: AppConstants.spaceMd),
              _ModeCard(
                title: 'Explore',
                description:
                    'Interactive learning activity where you predict outcomes and explore stages.',
                icon: Icons.explore,
                onTap: () => context.pushNamed(
                  'explore',
                  pathParameters: {'lessonId': lessonId},
                ),
              ),
              const SizedBox(height: AppConstants.spaceMd),
              _ModeCard(
                title: 'Read & Touch',
                description:
                    'Structured accessible sections, Braille-compatible text, and optional tactile tips.',
                icon: Icons.touch_app,
                onTap: () => context.pushNamed(
                  'readTouch',
                  pathParameters: {'lessonId': lessonId},
                ),
              ),
              const SizedBox(height: AppConstants.spaceLg),
              AccessibleButton(
                label: 'Take Adaptive Quiz',
                icon: Icons.quiz,
                outlined: true,
                onPressed: () => context.pushNamed(
                  'quiz',
                  pathParameters: {'lessonId': lessonId},
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String description;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      label: '$title mode. $description',
      hint: 'Double tap to open $title mode',
      excludeSemantics: true,
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
          onTap: onTap,
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(minHeight: AppConstants.largeTouchTarget),
            child: Padding(
              padding: const EdgeInsets.all(AppConstants.spaceMd),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: scheme.primaryContainer,
                    foregroundColor: scheme.onPrimaryContainer,
                    child: Icon(icon, size: 30),
                  ),
                  const SizedBox(width: AppConstants.spaceMd),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: textTheme.titleLarge),
                        const SizedBox(height: AppConstants.spaceXs),
                        Text(description, style: textTheme.bodyMedium),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, size: 28),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
