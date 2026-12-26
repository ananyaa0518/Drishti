import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';

/// Accessible audio playback card separating spoken narration from visual text
/// without emitting duplicate title + summary announcements.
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
  final String? accessibleSummary;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spaceMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              label: accessibleSummary != null
                  ? '$title. $accessibleSummary'
                  : title,
              excludeSemantics: true,
              child: Row(
                children: [
                  const Icon(Icons.volume_up, size: 24),
                  const SizedBox(width: AppConstants.spaceSm),
                  Expanded(child: Text(title, style: textTheme.titleMedium)),
                ],
              ),
            ),
            const SizedBox(height: AppConstants.spaceSm),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: onTogglePlay,
                    icon: Icon(isPlaying ? Icons.pause : Icons.play_arrow),
                    label: Text(isPlaying ? 'Pause' : 'Play'),
                  ),
                ),
                if (onRepeat != null) ...[
                  const SizedBox(width: AppConstants.spaceSm),
                  OutlinedButton.icon(
                    onPressed: onRepeat,
                    icon: const Icon(Icons.replay),
                    label: const Text('Repeat'),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
