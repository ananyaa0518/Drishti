import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_constants.dart';

/// Reusable lesson introduction card displaying the lesson title and
/// class/grade. Uses an optional [footer] slot so additional lesson details
/// can be added cleanly later without restructuring the card.
class LessonIntroCard extends StatelessWidget {
  const LessonIntroCard({
    super.key,
    required this.title,
    required this.classLevel,
    this.footer,
  });

  final String title;
  final String classLevel;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spaceLg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              header: true,
              child: Text(
                title,
                style: textTheme.headlineMedium,
              ),
            ),
            const SizedBox(height: AppConstants.spaceSm),
            Text(
              classLevel,
              style: textTheme.titleMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            if (footer != null) ...[
              const SizedBox(height: AppConstants.spaceMd),
              footer!,
            ],
          ],
        ),
      ),
    );
  }
}
