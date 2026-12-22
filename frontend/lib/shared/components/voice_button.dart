import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';

/// Prominent voice-command button with icon + text (never icon/color only).
class VoiceButton extends StatelessWidget {
  const VoiceButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isListening = false,
    this.semanticHint,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isListening;
  final String? semanticHint;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final displayLabel = isListening ? 'Listening...' : label;

    return Semantics(
      button: true,
      label: displayLabel,
      hint: semanticHint ?? 'Double tap to speak',
      liveRegion: isListening,
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: AppConstants.largeTouchTarget,
        ),
        child: ElevatedButton.icon(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: isListening ? scheme.secondary : scheme.primary,
            foregroundColor:
                isListening ? scheme.onSecondary : scheme.onPrimary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppConstants.radiusLg),
            ),
          ),
          icon: Icon(isListening ? Icons.graphic_eq : Icons.mic, size: 28),
          label: Text(displayLabel),
        ),
      ),
    );
  }
}
