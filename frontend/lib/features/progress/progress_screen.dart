import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../data/models/activity_checkpoint.dart';
import '../../data/models/learning_progress.dart';
import '../../data/models/lesson.dart';
import '../../data/models/quiz_result.dart';
import '../../data/models/subject.dart';
import '../../data/repositories/drishti_scope.dart';
import '../../shared/components/components.dart';
import '../../shared/widgets/accessible_page_scaffold.dart';

class _DashboardData {
  const _DashboardData({
    required this.progress,
    required this.quizResults,
    required this.subjects,
    required this.lessonsById,
    required this.checkpoints,
  });

  final List<LearningProgress> progress;
  final List<QuizResult> quizResults;
  final List<Subject> subjects;
  final Map<String, Lesson> lessonsById;
  final List<ActivityCheckpoint> checkpoints;
}

/// F7 Progress Dashboard deriving all values strictly from local saved records.
class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  Future<_DashboardData> _load(BuildContext context) async {
    final controller = DrishtiScope.of(context);
    final childId = controller.activeProfile?.id ?? '';
    final progress = await controller.progressRepository.getProgress(childId);
    final quizResults =
        await controller.quizRepository.getQuizResults(childId);
    final subjects = await controller.curriculumRepository.getSubjects();
    final checkpoints =
        await controller.progressRepository.getAllCheckpoints();

    final lessonsById = <String, Lesson>{};
    for (final subject in subjects) {
      final lessons =
          await controller.curriculumRepository.getLessonsBySubject(subject.id);
      for (final lesson in lessons) {
        lessonsById[lesson.id] = lesson;
      }
    }

    return _DashboardData(
      progress: progress,
      quizResults: quizResults,
      subjects: subjects,
      lessonsById: lessonsById,
      checkpoints: checkpoints,
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AccessiblePageScaffold(
      title: 'My Progress',
      body: FutureBuilder<_DashboardData>(
        future: _load(context),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingState(message: 'Loading your progress...');
          }
          if (snapshot.hasError) {
            return const ErrorState(message: 'Could not load progress records.');
          }
          final data = snapshot.data!;
          final startedCount = data.progress.where((p) => p.started).length;
          final completedCount =
              data.progress.where((p) => p.isCompleted).length;

          // Compute learning mode usage strictly from saved records
          final modeUsage = <String, int>{
            'listen': 0,
            'explore': 0,
            'read_touch': 0,
          };
          for (final p in data.progress) {
            for (final m in p.completedModes) {
              if (modeUsage.containsKey(m)) modeUsage[m] = modeUsage[m]! + 1;
            }
          }
          for (final c in data.checkpoints) {
            if (modeUsage.containsKey(c.learningMode) &&
                modeUsage[c.learningMode] == 0) {
              modeUsage[c.learningMode] = 1;
            }
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Overview counts
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppConstants.spaceMd),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text('Overview', style: textTheme.headlineSmall),
                      ),
                      const SizedBox(height: AppConstants.spaceSm),
                      _SummaryRow(
                        label: 'Lessons Started',
                        value: '$startedCount',
                      ),
                      _SummaryRow(
                        label: 'Lessons Completed',
                        value: '$completedCount',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppConstants.spaceLg),

              // Progress by Subject
              Semantics(
                header: true,
                child: Text('Progress by Subject', style: textTheme.headlineSmall),
              ),
              const SizedBox(height: AppConstants.spaceSm),
              for (final subject in data.subjects) ...[
                _SubjectProgressCard(
                  subject: subject,
                  progressItems: data.progress,
                  lessonsById: data.lessonsById,
                ),
                const SizedBox(height: AppConstants.spaceSm),
              ],
              const SizedBox(height: AppConstants.spaceLg),

              // Learning Mode Usage
              Semantics(
                header: true,
                child: Text('Learning Mode Usage', style: textTheme.headlineSmall),
              ),
              const SizedBox(height: AppConstants.spaceSm),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppConstants.spaceMd),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SummaryRow(
                        label: 'Listen',
                        value: '${modeUsage['listen']} lessons',
                      ),
                      _SummaryRow(
                        label: 'Explore',
                        value: '${modeUsage['explore']} lessons',
                      ),
                      _SummaryRow(
                        label: 'Read & Touch',
                        value: '${modeUsage['read_touch']} lessons',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppConstants.spaceLg),

              // Recent Learning Activity
              Semantics(
                header: true,
                child: Text(
                  'Recent Learning Activity',
                  style: textTheme.headlineSmall,
                ),
              ),
              const SizedBox(height: AppConstants.spaceSm),
              if (data.progress.isEmpty)
                const EmptyState(
                  title: 'No Lesson Activity Yet',
                  message: 'Start a lesson to track your activity here.',
                )
              else
                for (final item in data.progress) ...[
                  Card(
                    child: ListTile(
                      leading: Icon(
                        item.isCompleted
                            ? Icons.check_circle
                            : Icons.timelapse,
                      ),
                      title: Text(
                        data.lessonsById[item.lessonId]?.title ??
                            item.lessonTitle,
                      ),
                      subtitle: Text(
                        'Status: ${item.isCompleted ? 'Completed' : 'In Progress'}'
                        ' • Progress: ${(item.progressPercentage * 100).round()}%'
                        '${item.quizCompleted ? ' • Quiz done' : ''}',
                      ),
                    ),
                  ),
                  const SizedBox(height: AppConstants.spaceSm),
                ],
              const SizedBox(height: AppConstants.spaceLg),

              // Quiz Results (kept separate from activity completion)
              Semantics(
                header: true,
                child: Text('Quiz Results', style: textTheme.headlineSmall),
              ),
              const SizedBox(height: AppConstants.spaceSm),
              if (data.quizResults.isEmpty)
                const EmptyState(
                  title: 'No Quiz Results Yet',
                  message: 'Complete a quiz to see your scores here.',
                )
              else
                for (final result in data.quizResults) ...[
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
    );
  }
}

class _SubjectProgressCard extends StatelessWidget {
  const _SubjectProgressCard({
    required this.subject,
    required this.progressItems,
    required this.lessonsById,
  });

  final Subject subject;
  final List<LearningProgress> progressItems;
  final Map<String, Lesson> lessonsById;

  @override
  Widget build(BuildContext context) {
    final subjectLessons =
        lessonsById.values.where((l) => l.subjectId == subject.id).toList();
    final total = subjectLessons.isEmpty ? 1 : subjectLessons.length;
    final completed = progressItems.where((p) {
      final lesson = lessonsById[p.lessonId];
      return lesson?.subjectId == subject.id && p.isCompleted;
    }).length;
    final ratio = (completed / total).clamp(0.0, 1.0);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spaceMd),
        child: DrishtiProgressIndicator(
          label: '${subject.name} ($completed of ${subjectLessons.length})',
          value: ratio,
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppConstants.spaceXs),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodyLarge),
            Text(value, style: Theme.of(context).textTheme.titleMedium),
          ],
        ),
      ),
    );
  }
}
