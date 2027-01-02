import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../data/repositories/drishti_scope.dart';
import '../../services/learning_audio_controller.dart';
import '../../shared/components/components.dart';
import '../../shared/widgets/accessible_page_scaffold.dart';
import '../../shared/widgets/narration_managed_content.dart';

/// Screen 1 of F2 Onboarding: Friendly Welcome screen with centralized
/// auto-narration through [LearningAudioController].
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  LearningAudioController? _audioController;
  bool _isPlaying = false;
  bool _autoPlayed = false;

  void _onAudioStateChanged() {
    if (!mounted || _audioController == null) return;
    final playing =
        _audioController!.isPlaying && _audioController!.activeMode == 'welcome';
    if (_isPlaying != playing) {
      setState(() => _isPlaying = playing);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = DrishtiScope.of(context);
    final audioCtrl = controller.audioController;
    if (_audioController != audioCtrl) {
      _audioController?.removeListener(_onAudioStateChanged);
      _audioController = audioCtrl;
      _audioController!.addListener(_onAudioStateChanged);
    }

    if (!_autoPlayed) {
      _autoPlayed = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _playIntro(force: false);
      });
    }
  }

  Future<void> _playIntro({required bool force}) async {
    if (!mounted) return;
    final controller = DrishtiScope.of(context);
    await controller.audioController.playLessonNarration(
      sourceKey: 'welcome:intro',
      spokenText: controller.strings.welcomeSpokenIntro,
      mode: 'welcome',
      language: controller.preferredLanguage,
      speechSpeed: controller.accessibility.speechSpeed,
      force: force,
    );
  }

  @override
  void dispose() {
    _audioController?.removeListener(_onAudioStateChanged);
    _audioController?.stop(onlyIfMode: 'welcome');
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = DrishtiScope.of(context);
    final strings = controller.strings;
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return AccessiblePageScaffold(
      title: AppConstants.appName,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppConstants.spaceMd),
          Center(
            child: ExcludeSemantics(
              child: CircleAvatar(
                radius: 44,
                backgroundColor: scheme.primaryContainer,
                foregroundColor: scheme.onPrimaryContainer,
                child: const Icon(Icons.hearing, size: 48),
              ),
            ),
          ),
          const SizedBox(height: AppConstants.spaceMd),
          Semantics(
            header: true,
            child: Text(
              strings.welcomeTitle,
              style: textTheme.displaySmall,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          NarrationManagedContent(
            controller: controller.audioController,
            mode: 'welcome',
            child: Text(
              strings.welcomeDescription,
              style: textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: AppConstants.spaceLg),
          AudioPlayer(
            title: strings.isHindi ? 'ऑडियो परिचय' : 'Audio Introduction',
            isPlaying: _isPlaying,
            accessibleSummary: strings.welcomeSpokenIntro,
            onTogglePlay: () {
              if (_isPlaying) {
                _audioController?.stop(onlyIfMode: 'welcome');
              } else {
                _playIntro(force: true);
              }
            },
            onRepeat: () => _playIntro(force: true),
          ),
          const SizedBox(height: AppConstants.spaceXl),
          AccessibleButton(
            label: strings.startLearning,
            icon: Icons.play_arrow,
            semanticHint: 'Opens local child profile setup',
            onPressed: () => context.pushNamed('profileSetup'),
          ),
        ],
      ),
    );
  }
}
