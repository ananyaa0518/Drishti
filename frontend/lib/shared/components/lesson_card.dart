import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../data/models/lesson.dart';

/// Accessible card representing a lesson.
class LessonCard extends StatelessWidget {
  const LessonCard({
    super.key,
    required this.lesson,
    required this.onTap,
    this.statusLabel,
  });

  final Lesson lesson;
  final VoidCallback onTap;
  final String? statusLabel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      label: statusLabel == null
          ? lesson.accessibleText
          : '${lesson.accessibleText}. Status: $statusLabel',
      hint: 'Double tap to start ${lesson.title}',
      excludeSemantics: true,
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppConstants.spaceMd),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(lesson.title, style: textTheme.titleLarge),
                    ),
                    const Icon(Icons.play_circle_outline, size: 28),
                  ],
                ),
                const SizedBox(height: AppConstants.spaceXs),
                Text(lesson.description, style: textTheme.bodyMedium),
                const SizedBox(height: AppConstants.spaceSm),
                Wrap(
                  spacing: AppConstants.spaceSm,
                  runSpacing: AppConstants.spaceXs,
                  children: [
                    Chip(
                      avatar: const Icon(Icons.schedule, size: 16),
                      label: Text('${lesson.estimatedMinutes} min'),
                    ),
                    Chip(
                      avatar: const Icon(Icons.school, size: 16),
                      label: Text(lesson.classLevel),
                    ),
                    if (statusLabel != null)
                      Chip(
                        avatar: const Icon(Icons.flag, size: 16),
                        label: Text(statusLabel!),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
