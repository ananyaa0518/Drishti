import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';

/// Accessible audio playback card that keeps controls clearly announced by
/// TalkBack without repeating the full narrated passage on the container node.
class AudioPlayer extends StatelessWidget {
  const AudioPlayer({
    super.key,
    required this.title,
    required this.isPlaying,
    required this.onTogglePlay,
    this.onRepeat,
    this.accessibleSummary,
  });

  final String title;
  final bool isPlaying;
  final VoidCallback onTogglePlay;
  final VoidCallback? onRepeat;

  /// Retained for backward compatibility with callers; not attached as a
  /// duplicate container label so TalkBack does not re-read narrated content.
  final String? accessibleSummary;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      container: true,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spaceMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const ExcludeSemantics(child: Icon(Icons.volume_up, size: 24)),
                  const SizedBox(width: AppConstants.spaceSm),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(title, style: textTheme.titleMedium),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.spaceSm),
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      button: true,
                      label: isPlaying ? 'Stop $title' : 'Play $title',
                      excludeSemantics: true,
                      child: ElevatedButton.icon(
                        onPressed: onTogglePlay,
                        icon: Icon(isPlaying ? Icons.stop : Icons.play_arrow),
                        label: Text(isPlaying ? 'Stop' : 'Play'),
                      ),
                    ),
                  ),
                  if (onRepeat != null) ...[
                    const SizedBox(width: AppConstants.spaceSm),
                    Semantics(
                      button: true,
                      label: 'Repeat $title',
                      excludeSemantics: true,
                      child: OutlinedButton.icon(
                        onPressed: onRepeat,
                        icon: const Icon(Icons.replay),
                        label: const Text('Repeat'),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
