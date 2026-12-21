import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../data/models/learning_progress.dart';
import '../../data/models/subject.dart';
import '../../data/repositories/drishti_scope.dart';
import '../../shared/components/components.dart';
import '../../shared/widgets/accessible_page_scaffold.dart';

/// F3 Home Screen: personalized greeting, Continue Learning (with first-time
/// state), progress summary, subject selection, Start Learning CTA, and
/// settings/accessibility shortcuts.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = DrishtiScope.of(context);
    final strings = controller.strings;
    final name = controller.activeProfile?.displayName ?? 'Friend';
    final childId = controller.activeProfile?.id ?? '';
    final textTheme = Theme.of(context).textTheme;

    return AccessiblePageScaffold(
      title: strings.homeTitle,
      actions: [
        IconButton(
          tooltip: strings.settingsTitle,
          icon: const Icon(Icons.settings),
          onPressed: () => context.pushNamed('settings'),
        ),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(strings.greeting(name), style: textTheme.headlineMedium),
          ),
          const SizedBox(height: AppConstants.spaceXs),
          Text(
            strings.isHindi
                ? 'आज आप क्या सीखना चाहते हैं?'
                : 'Ready to learn something exciting today?',
            style: textTheme.bodyLarge,
          ),
          const SizedBox(height: AppConstants.spaceLg),

          // Continue Learning + Progress Summary
          FutureBuilder<List<LearningProgress>>(
            future: controller.progressRepository.getProgress(childId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const LoadingState(message: 'Loading your progress...');
              }
              final progressItems = snapshot.data ?? const [];
              final unfinished = progressItems
                  .where((p) => p.started && !p.isCompleted)
                  .toList();
              final completedCount =
                  progressItems.where((p) => p.isCompleted).length;
              // Never resume a completed lesson as unfinished!
              final latest = unfinished.isNotEmpty ? unfinished.first : null;
              final totalLessonsEstimate = 4;
              final progressRatio =
                  (completedCount / totalLessonsEstimate).clamp(0.0, 1.0);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      strings.isHindi ? 'सीखना जारी रखें' : 'Continue Learning',
                      style: textTheme.headlineSmall,
                    ),
                  ),
                  const SizedBox(height: AppConstants.spaceSm),
                  if (latest == null)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppConstants.spaceMd),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.auto_stories, size: 24),
                                const SizedBox(width: AppConstants.spaceSm),
                                Expanded(
                                  child: Text(
                                    strings.isHindi
                                        ? 'अपना पहला पाठ शुरू करें!'
                                        : 'Start Your First Lesson!',
                                    style: textTheme.titleLarge,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppConstants.spaceXs),
                            Text(
                              strings.isHindi
                                  ? 'अपनी पसंद का विषय चुनें और आवाज के साथ सीखना शुरू करें।'
                                  : 'Choose a subject below to begin your first voice-guided lesson.',
                              style: textTheme.bodyMedium,
                            ),
                            const SizedBox(height: AppConstants.spaceMd),
                            AccessibleButton(
                              label: strings.startLearning,
                              icon: Icons.play_arrow,
                              onPressed: () => context.pushNamed('subjects'),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppConstants.spaceMd),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  latest.isCompleted
                                      ? Icons.check_circle
                                      : Icons.timelapse,
                                  size: 24,
                                ),
                                const SizedBox(width: AppConstants.spaceSm),
                                Expanded(
                                  child: Text(
                                    latest.lessonTitle,
                                    style: textTheme.titleLarge,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppConstants.spaceXs),
                            Text(
                              'Status: ${latest.isCompleted ? 'Completed' : 'In Progress'}',
                              style: textTheme.bodyMedium,
                            ),
                            const SizedBox(height: AppConstants.spaceMd),
                            AccessibleButton(
                              label: latest.currentLearningMode != null
                                  ? 'Resume ${latest.currentLearningMode == 'read_touch' ? 'Read & Touch' : (latest.currentLearningMode == 'explore' ? 'Explore' : 'Listen')}'
                                  : 'Continue Lesson',
                              icon: Icons.play_arrow,
                              onPressed: () {
                                final modeRoute = switch (latest.currentLearningMode) {
                                  'explore' => 'explore',
                                  'read_touch' => 'readTouch',
                                  'listen' => 'listen',
                                  _ => 'lessonIntro',
                                };
                                context.pushNamed(
                                  modeRoute,
                                  pathParameters: {'lessonId': latest.lessonId},
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: AppConstants.spaceLg),
                  Semantics(
                    header: true,
                    child: Text(
                      strings.isHindi ? 'प्रगति सारांश' : 'Progress Summary',
                      style: textTheme.headlineSmall,
                    ),
                  ),
                  const SizedBox(height: AppConstants.spaceSm),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppConstants.spaceMd),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          DrishtiProgressIndicator(
                            label:
                                '$completedCount of $totalLessonsEstimate lessons completed',
                            value: progressRatio,
                          ),
                          const SizedBox(height: AppConstants.spaceSm),
                          AccessibleButton(
                            label: strings.isHindi
                                ? 'पूरी प्रगति देखें'
                                : 'View Full Progress',
                            icon: Icons.insights,
                            outlined: true,
                            onPressed: () => context.pushNamed('progress'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: AppConstants.spaceLg),
          Semantics(
            header: true,
            child: Text(
              strings.isHindi ? 'विषय चुनें' : 'Choose a Subject',
              style: textTheme.headlineSmall,
            ),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          FutureBuilder<List<Subject>>(
            future: controller.curriculumRepository.getSubjects(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const LoadingState(message: 'Loading subjects...');
              }
              if (snapshot.hasError) {
                return const ErrorState(message: 'Could not load subjects.');
              }
              final subjects = snapshot.data ?? const [];
              if (subjects.isEmpty) {
                return const EmptyState(
                  title: 'No Subjects Available',
                  message: 'Subjects will appear here when added.',
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final subject in subjects) ...[
                    SubjectCard(
                      subject: subject,
                      onTap: () => context.pushNamed(
                        'lessons',
                        pathParameters: {'subjectId': subject.id},
                      ),
                    ),
                    const SizedBox(height: AppConstants.spaceSm),
                  ],
                  AccessibleButton(
                    label: strings.isHindi
                        ? 'सभी विषय देखें'
                        : 'Browse All Subjects',
                    icon: Icons.school,
                    outlined: true,
                    onPressed: () => context.pushNamed('subjects'),
                  ),
                ],
              );
            },
          ),

          const SizedBox(height: AppConstants.spaceLg),
          VoiceButton(
            label: strings.isHindi ? 'आवाज़ से आदेश दें' : 'Speak a Command',
            onPressed: () async {
              final text = await controller.speechService.listenOnce(
                language: controller.accessibility.speechLanguage,
              );
              if (!context.mounted) return;
              AccessibleDialog.show(
                context,
                title: 'Voice Demo',
                message: 'Mock speech recognized: "$text"',
              );
            },
          ),
          const SizedBox(height: AppConstants.spaceMd),
          AccessibleButton(
            label: strings.isHindi ? 'AI ट्यूटर से पूछें' : 'Ask AI Tutor',
            icon: Icons.record_voice_over,
            outlined: true,
            onPressed: () => context.pushNamed('tutor'),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          AccessibleButton(
            label: strings.settingsTitle,
            icon: Icons.accessibility_new,
            outlined: true,
            onPressed: () => context.pushNamed('settings'),
          ),
        ],
      ),
    );
  }
}
