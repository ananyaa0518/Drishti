import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../data/models/learning_progress.dart';
import '../../data/models/quiz_result.dart';
import '../../data/repositories/drishti_scope.dart';
import '../../shared/components/components.dart';
import '../../shared/widgets/accessible_page_scaffold.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = DrishtiScope.of(context);
    final childId = controller.activeProfile?.id ?? '';
    final textTheme = Theme.of(context).textTheme;

    return AccessiblePageScaffold(
      title: 'My Progress',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text('Lesson Activity Progress', style: textTheme.headlineSmall),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          FutureBuilder<List<LearningProgress>>(
            future: controller.progressRepository.getProgress(childId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const LoadingState(message: 'Loading activity progress...');
              }
              final items = snapshot.data ?? const [];
              if (items.isEmpty) {
                return const EmptyState(
                  title: 'No Lesson Activity Yet',
                  message: 'Start a lesson to track your progress here.',
                );
              }
              return Column(
                children: [
                  for (final item in items) ...[
                    Card(
                      child: ListTile(
                        leading: Icon(
                          item.isCompleted
                              ? Icons.check_circle
                              : Icons.timelapse,
                        ),
                        title: Text(item.lessonTitle),
                        subtitle: Text(
                          'Status: ${item.completionStatus} • Attempts: ${item.totalAttempts}',
                        ),
                      ),
                    ),
                    const SizedBox(height: AppConstants.spaceSm),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: AppConstants.spaceLg),
          Semantics(
            header: true,
            child: Text('Quiz Results', style: textTheme.headlineSmall),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          FutureBuilder<List<QuizResult>>(
            future: controller.quizRepository.getQuizResults(childId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const LoadingState(message: 'Loading quiz results...');
              }
              final results = snapshot.data ?? const [];
              if (results.isEmpty) {
                return const EmptyState(
                  title: 'No Quiz Results Yet',
                  message: 'Complete a quiz to see your scores here.',
                );
              }
              return Column(
                children: [
                  for (final result in results) ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppConstants.spaceMd),
                        child: DrishtiProgressIndicator(
                          label:
                              '${result.lessonTitle} (${result.score}/${result.totalQuestions})',
                          value: result.accuracy,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppConstants.spaceSm),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
