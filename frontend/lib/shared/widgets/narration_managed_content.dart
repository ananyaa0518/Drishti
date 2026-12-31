import 'package:material_ui/material_ui.dart';

import '../../services/learning_audio_controller.dart';

/// Coordinates educational text semantics with Drishti's centralized
/// [LearningAudioController] lifecycle.
///
/// While Drishti TTS is actively narrating the matching [mode] (and optional
/// [sourceKey]), semantics on [child] are excluded so Android TalkBack does not
/// read the same educational passage simultaneously.
///
/// The instant narration pauses, stops, finishes, or fails, [child] is exposed
/// to TalkBack and refreshable Braille displays again so the child can always
/// access the written text intentionally.
///
/// Do NOT wrap interactive controls, headings, or Braille-only sections here.
class NarrationManagedContent extends StatelessWidget {
  const NarrationManagedContent({
    super.key,
    required this.controller,
    required this.mode,
    this.sourceKey,
    required this.child,
  });

  final LearningAudioController controller;
  final String mode;
  final String? sourceKey;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, child) {
        final narrating = controller.isNarrating(
          mode: mode,
          sourceKey: sourceKey,
        );
        return ExcludeSemantics(
          excluding: narrating,
          child: child!,
        );
      },
      child: child,
    );
  }
}
