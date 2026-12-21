import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/accessibility/accessibility_settings.dart';
import '../../core/constants/app_constants.dart';
import '../../data/repositories/drishti_scope.dart';
import '../../shared/components/components.dart';
import '../../shared/widgets/accessible_page_scaffold.dart';

class AccessibilitySetupScreen extends StatelessWidget {
  const AccessibilitySetupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = DrishtiScope.of(context);
    final settings = controller.accessibility;

    return AccessiblePageScaffold(
      title: 'Accessibility Setup',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwitchListTile(
            title: const Text('Audio Guidance'),
            subtitle: const Text('Play spoken instructions and earcons'),
            value: settings.audioEnabled,
            onChanged: (v) => controller.updateAccessibility(
              settings.copyWith(audioEnabled: v),
            ),
          ),
          SwitchListTile(
            title: const Text('Braille Support'),
            subtitle: const Text('Enable Braille prompts and tactile cards'),
            value: settings.brailleEnabled,
            onChanged: (v) => controller.updateAccessibility(
              settings.copyWith(
                brailleEnabled: v,
                preferredBrailleInput: v
                    ? BrailleInputMode.onScreenBraille
                    : BrailleInputMode.none,
              ),
            ),
          ),
          SwitchListTile(
            title: const Text('High-Contrast Dark Theme'),
            subtitle: const Text('Strong yellow-on-navy contrast for low vision'),
            value: settings.highContrastEnabled,
            onChanged: (v) => controller.updateAccessibility(
              settings.copyWith(highContrastEnabled: v),
            ),
          ),
          const SizedBox(height: AppConstants.spaceMd),
          Text(
            'Speech Speed: ${settings.speechSpeed.toStringAsFixed(2)}x',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Slider(
            value: settings.speechSpeed,
            min: AppConstants.minSpeechSpeed,
            max: AppConstants.maxSpeechSpeed,
            divisions: 10,
            label: '${settings.speechSpeed.toStringAsFixed(2)}x',
            onChanged: (v) => controller.updateAccessibility(
              settings.copyWith(speechSpeed: v),
            ),
          ),
          const SizedBox(height: AppConstants.spaceLg),
          AccessibleButton(
            label: 'Continue to Home',
            icon: Icons.home,
            onPressed: () => context.goNamed('home'),
          ),
        ],
      ),
    );
  }
}
