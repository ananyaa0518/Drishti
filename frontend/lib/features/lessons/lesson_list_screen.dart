import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../data/models/learning_progress.dart';
import '../../data/models/lesson.dart';
import '../../data/models/subject.dart';
import '../../data/repositories/drishti_scope.dart';
import '../../shared/components/components.dart';
import '../../shared/widgets/accessible_page_scaffold.dart';

class LessonListScreen extends StatelessWidget {
  const LessonListScreen({super.key, required this.subjectId});

  final String subjectId;

  Future<({Subject? subject, List<Lesson> lessons, Map<String, String> statusByLesson})>
      _load(BuildContext context) async {
    final controller = DrishtiScope.of(context);
    final subjects = await controller.curriculumRepository.getSubjects();
    Subject? selected;
    for (final s in subjects) {
      if (s.id == subjectId) {
        selected = s;
        break;
      }
    }
    final lessons =
        await controller.curriculumRepository.getLessonsBySubject(subjectId);
    final childId = controller.activeProfile?.id ?? '';
    final List<LearningProgress> progress =
        await controller.progressRepository.getProgress(childId);
    final statusMap = {
      for (final p in progress) p.lessonId: p.completionStatus,
    };
    return (subject: selected, lessons: lessons, statusByLesson: statusMap);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AccessiblePageScaffold(
      title: 'Choose a Lesson',
      body: FutureBuilder(
        future: _load(context),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingState(message: 'Loading lessons...');
          }
          if (snapshot.hasError) {
            return const ErrorState(message: 'Could not load lessons.');
          }
          final data = snapshot.data;
          final subject = data?.subject;
          final lessons = data?.lessons ?? const [];
          final statusMap = data?.statusByLesson ?? const {};

          if (lessons.isEmpty) {
            return EmptyState(
              title: 'No Lessons Found',
              message: subject == null
                  ? 'Please choose another subject.'
                  : 'No lessons are available for ${subject.name} yet.',
              actionLabel: 'Back to Subjects',
              onAction: () => context.pop(),
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (subject != null) ...[
                Semantics(
                  header: true,
                  child: Text(subject.name, style: textTheme.headlineMedium),
                ),
                const SizedBox(height: AppConstants.spaceXs),
                Text(subject.description, style: textTheme.bodyLarge),
                const SizedBox(height: AppConstants.spaceLg),
              ],
              for (final lesson in lessons) ...[
                LessonCard(
                  lesson: lesson,
                  statusLabel: statusMap[lesson.id] ?? lesson.completionStatus,
                  onTap: () => context.pushNamed(
                    'lessonIntro',
                    pathParameters: {'lessonId': lesson.id},
                  ),
                ),
                const SizedBox(height: AppConstants.spaceMd),
              ],
            ],
          );
        },
      ),
    );
  }
}
