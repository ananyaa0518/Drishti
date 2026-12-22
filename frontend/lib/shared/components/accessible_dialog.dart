import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import 'accessible_button.dart';

/// Accessible modal dialog with explicit semantic title and large buttons.
class AccessibleDialog extends StatelessWidget {
  const AccessibleDialog({
    super.key,
    required this.title,
    required this.message,
    this.confirmLabel = 'OK',
    this.cancelLabel,
  });

  final String title;
  final String message;
  final String confirmLabel;
  final String? cancelLabel;

  static Future<bool?> show(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'OK',
    String? cancelLabel,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AccessibleDialog(
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Semantics(header: true, child: Text(title)),
      content: Text(message),
      actionsPadding: const EdgeInsets.all(AppConstants.spaceMd),
      actions: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AccessibleButton(
              label: confirmLabel,
              onPressed: () => Navigator.of(context).pop(true),
            ),
            if (cancelLabel != null) ...[
              const SizedBox(height: AppConstants.spaceSm),
              AccessibleButton(
                label: cancelLabel!,
                outlined: true,
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
