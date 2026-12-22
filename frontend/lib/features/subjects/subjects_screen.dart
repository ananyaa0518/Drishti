import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../data/models/subject.dart';
import '../../data/repositories/drishti_scope.dart';
import '../../shared/components/components.dart';
import '../../shared/widgets/accessible_page_scaffold.dart';

class SubjectsScreen extends StatelessWidget {
  const SubjectsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = DrishtiScope.of(context).curriculumRepository;

    return AccessiblePageScaffold(
      title: 'Choose a Subject',
      body: FutureBuilder<List<Subject>>(
        future: repo.getSubjects(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingState(message: 'Loading subjects...');
          }
          if (snapshot.hasError) {
            return ErrorState(message: 'Could not load subjects.');
          }
          final subjects = snapshot.data ?? const [];
          if (subjects.isEmpty) {
            return const EmptyState(
              title: 'No Subjects Yet',
              message: 'Subjects will appear here when ready.',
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
                const SizedBox(height: AppConstants.spaceMd),
              ],
            ],
          );
        },
      ),
    );
  }
}
