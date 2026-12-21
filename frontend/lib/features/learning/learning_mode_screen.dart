import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../shared/components/components.dart';
import '../../shared/widgets/accessible_page_scaffold.dart';

class LearningModeScreen extends StatelessWidget {
  const LearningModeScreen({super.key, required this.lessonId});

  final String lessonId;

  @override
  Widget build(BuildContext context) {
    return AccessiblePageScaffold(
      title: 'Choose Learning Mode',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Pick how you want to learn this lesson.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: AppConstants.spaceLg),
          AccessibleButton(
            label: 'Listen — Spoken Story',
            icon: Icons.headphones,
            onPressed: () => context.pushNamed(
              'listen',
              pathParameters: {'lessonId': lessonId},
            ),
          ),
          const SizedBox(height: AppConstants.spaceMd),
          AccessibleButton(
            label: 'Explore — Interactive Choices',
            icon: Icons.explore,
            onPressed: () => context.pushNamed(
              'explore',
              pathParameters: {'lessonId': lessonId},
            ),
          ),
          const SizedBox(height: AppConstants.spaceMd),
          AccessibleButton(
            label: 'Read & Touch — Braille',
            icon: Icons.touch_app,
            onPressed: () => context.pushNamed(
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
      ),
    );
  }
}
