import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../data/models/lesson.dart';
import '../../data/repositories/drishti_scope.dart';
import '../../shared/components/components.dart';
import '../../shared/widgets/accessible_page_scaffold.dart';

class LessonListScreen extends StatelessWidget {
  const LessonListScreen({super.key, required this.subjectId});

  final String subjectId;

  @override
  Widget build(BuildContext context) {
    final repo = DrishtiScope.of(context).curriculumRepository;

    return AccessiblePageScaffold(
      title: 'Choose a Lesson',
      body: FutureBuilder<List<Lesson>>(
        future: repo.getLessonsBySubject(subjectId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingState(message: 'Loading lessons...');
          }
          if (snapshot.hasError) {
            return const ErrorState(message: 'Could not load lessons.');
          }
          final lessons = snapshot.data ?? const [];
          if (lessons.isEmpty) {
            return const EmptyState(
              title: 'No Lessons Found',
              message: 'Please choose another subject.',
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final lesson in lessons) ...[
                LessonCard(
                  lesson: lesson,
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
