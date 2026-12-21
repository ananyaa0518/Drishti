import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../data/repositories/drishti_scope.dart';
import '../../shared/components/components.dart';
import '../../shared/widgets/accessible_page_scaffold.dart';

class ListenModeScreen extends StatefulWidget {
  const ListenModeScreen({super.key, required this.lessonId});
  final String lessonId;

  @override
  State<ListenModeScreen> createState() => _ListenModeScreenState();
}

class _ListenModeScreenState extends State<ListenModeScreen> {
  bool _isPlaying = false;

  @override
  Widget build(BuildContext context) {
    final controller = DrishtiScope.of(context);
    return AccessiblePageScaffold(
      title: 'Listen Mode',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Guided audio narration placeholder for lesson ${widget.lessonId}.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: AppConstants.spaceMd),
          AudioPlayer(
            title: 'Guided Story Audio',
            isPlaying: _isPlaying,
            onTogglePlay: () {
              setState(() => _isPlaying = !_isPlaying);
              if (_isPlaying) {
                controller.audioService.playSpokenText('Mock lesson narration');
              } else {
                controller.audioService.stop();
              }
            },
            onRepeat: () =>
                controller.audioService.playSpokenText('Mock lesson narration'),
          ),
          const SizedBox(height: AppConstants.spaceLg),
          AccessibleButton(
            label: 'Ask AI Tutor',
            icon: Icons.record_voice_over,
            outlined: true,
            onPressed: () => context.pushNamed('tutor'),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          AccessibleButton(
            label: 'Continue to Quiz',
            icon: Icons.quiz,
            onPressed: () => context.pushNamed(
              'quiz',
              pathParameters: {'lessonId': widget.lessonId},
            ),
          ),
        ],
      ),
    );
  }
}

class ExploreModeScreen extends StatefulWidget {
  const ExploreModeScreen({super.key, required this.lessonId});
  final String lessonId;

  @override
  State<ExploreModeScreen> createState() => _ExploreModeScreenState();
}

class _ExploreModeScreenState extends State<ExploreModeScreen> {
  String _stage = 'Stage 1: Ready to explore';

  @override
  Widget build(BuildContext context) {
    return AccessiblePageScaffold(
      title: 'Explore Mode',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            liveRegion: true,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(AppConstants.spaceMd),
                child: Text(_stage, style: Theme.of(context).textTheme.titleLarge),
              ),
            ),
          ),
          const SizedBox(height: AppConstants.spaceLg),
          AccessibleButton(
            label: 'Next Simulation Step',
            icon: Icons.arrow_forward,
            onPressed: () =>
                setState(() => _stage = 'Stage 2: State updated (mock deterministic)'),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          AccessibleButton(
            label: 'Reset Simulation',
            icon: Icons.replay,
            outlined: true,
            onPressed: () =>
                setState(() => _stage = 'Stage 1: Ready to explore'),
          ),
          const SizedBox(height: AppConstants.spaceLg),
          AccessibleButton(
            label: 'Ask AI Tutor',
            icon: Icons.record_voice_over,
            outlined: true,
            onPressed: () => context.pushNamed('tutor'),
          ),
        ],
      ),
    );
  }
}

class ReadTouchModeScreen extends StatelessWidget {
  const ReadTouchModeScreen({super.key, required this.lessonId});
  final String lessonId;

  @override
  Widget build(BuildContext context) {
    final brailleOn = DrishtiScope.of(context).accessibility.brailleEnabled;
    return AccessiblePageScaffold(
      title: 'Read & Touch Mode',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppConstants.spaceMd),
              child: Text(
                brailleOn
                    ? 'Braille support is enabled. Connect your refreshable display or use on-screen Braille.'
                    : 'Braille support is currently off. You can still read this lesson with TalkBack or VoiceOver.',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
          ),
          const SizedBox(height: AppConstants.spaceLg),
          AccessibleButton(
            label: 'Open Accessibility Settings',
            icon: Icons.accessibility_new,
            outlined: true,
            onPressed: () => context.pushNamed('settings'),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          AccessibleButton(
            label: 'Go to Quiz',
            icon: Icons.quiz,
            onPressed: () => context.pushNamed(
              'quiz',
              pathParameters: {'lessonId': lessonId},
            ),
          ),
        ],
      ),
    );
  }
}
