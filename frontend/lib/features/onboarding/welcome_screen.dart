import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../data/repositories/drishti_scope.dart';
import '../../shared/components/components.dart';
import '../../shared/widgets/accessible_page_scaffold.dart';

/// Screen 1 of F2 Onboarding: Friendly Welcome screen with audio introduction.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  bool _isPlaying = false;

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
            child: Semantics(
              image: true,
              label: 'Drishti logo',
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
          Text(
            strings.welcomeDescription,
            style: textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppConstants.spaceLg),
          AudioPlayer(
            title: strings.isHindi ? 'ऑडियो परिचय' : 'Audio Introduction',
            isPlaying: _isPlaying,
            accessibleSummary: strings.welcomeSpokenIntro,
            onTogglePlay: () {
              setState(() => _isPlaying = !_isPlaying);
              if (_isPlaying) {
                controller.audioService.playSpokenText(
                  strings.welcomeSpokenIntro,
                  language: controller.preferredLanguage,
                );
              } else {
                controller.audioService.stop();
              }
            },
            onRepeat: () {
              setState(() => _isPlaying = true);
              controller.audioService.playSpokenText(
                strings.welcomeSpokenIntro,
                language: controller.preferredLanguage,
              );
            },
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
