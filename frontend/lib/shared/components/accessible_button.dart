import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';

/// Accessible primary/secondary button with large touch target and explicit
/// semantic label & hint for TalkBack / VoiceOver users.
class AccessibleButton extends StatelessWidget {
  const AccessibleButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.semanticLabel,
    this.semanticHint,
    this.icon,
    this.outlined = false,
    this.selected,
  });

  final String label;
  final VoidCallback? onPressed;
  final String? semanticLabel;
  final String? semanticHint;
  final IconData? icon;
  final bool outlined;
  final bool? selected;

  @override
  Widget build(BuildContext context) {
    final child = icon == null
        ? Text(label, textAlign: TextAlign.center)
        : Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(child: Icon(icon, size: 22)),
              const SizedBox(width: AppConstants.spaceSm),
              Flexible(child: Text(label, textAlign: TextAlign.center)),
            ],
          );

    return Semantics(
      button: true,
      enabled: onPressed != null,
      selected: selected,
      label: semanticLabel ?? label,
      hint: semanticHint,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: AppConstants.minTouchTarget,
        ),
        child: outlined
            ? OutlinedButton(onPressed: onPressed, child: child)
            : ElevatedButton(onPressed: onPressed, child: child),
      ),
    );
  }
}
