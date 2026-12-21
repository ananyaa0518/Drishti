import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../data/models/subject.dart';

/// Accessible card representing a curriculum subject.
class SubjectCard extends StatelessWidget {
  const SubjectCard({
    super.key,
    required this.subject,
    required this.onTap,
  });

  final Subject subject;
  final VoidCallback onTap;

  IconData _iconFor(String key) {
    return switch (key) {
      'math' => Icons.calculate,
      'science' => Icons.water_drop,
      'hindi' => Icons.menu_book,
      'english' => Icons.translate,
      _ => Icons.school,
    };
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      label: subject.accessibleText,
      hint: 'Double tap to open ${subject.name} lessons',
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
                    radius: 26,
                    backgroundColor: scheme.primaryContainer,
                    foregroundColor: scheme.onPrimaryContainer,
                    child: Icon(_iconFor(subject.iconKey), size: 28),
                  ),
                  const SizedBox(width: AppConstants.spaceMd),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(subject.name, style: textTheme.titleLarge),
                        const SizedBox(height: AppConstants.spaceXs),
                        Text(subject.description, style: textTheme.bodyMedium),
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
