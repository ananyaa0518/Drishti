import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../data/models/lesson.dart';

/// Accessible card representing a lesson with explicit icon + text status
/// (never communicates status through color alone).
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

  (IconData, String) _statusPresentation(String status) {
    return switch (status) {
      'completed' => (Icons.check_circle, 'Completed'),
      'in_progress' => (Icons.timelapse, 'In Progress'),
      _ => (Icons.circle_outlined, 'Not Started'),
    };
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final rawStatus = statusLabel ?? lesson.completionStatus;
    final (statusIcon, readableStatus) = _statusPresentation(rawStatus);

    return Semantics(
      button: true,
      label:
          '${lesson.title}. ${lesson.description} ${lesson.estimatedMinutes} minutes. Status: $readableStatus.',
      hint: 'Double tap to open ${lesson.title} introduction',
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
                      Chip(
                        avatar: Icon(statusIcon, size: 16),
                        label: Text(readableStatus),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
