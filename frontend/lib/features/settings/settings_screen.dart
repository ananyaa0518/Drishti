import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/accessibility/accessibility_settings.dart';
import '../../core/constants/app_constants.dart';
import '../../data/repositories/drishti_scope.dart';
import '../../shared/components/components.dart';
import '../../shared/widgets/accessible_page_scaffold.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = DrishtiScope.of(context);
    final settings = controller.accessibility;
    final profile = controller.activeProfile;
    final strings = controller.strings;

    return AccessiblePageScaffold(
      title: strings.settingsTitle,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.person),
              title: Text(profile?.displayName ?? 'No profile set'),
              subtitle: Text(
                '${profile?.classLevel ?? ''} • Language: ${strings.languageDisplayName}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.pushNamed('profileSetup'),
            ),
          ),
          const SizedBox(height: AppConstants.spaceMd),
          SwitchListTile(
            title: const Text('Screen-Reader Preference'),
            subtitle: const Text('TalkBack is controlled in Android settings'),
            value: settings.screenReaderPreferred,
            onChanged: (v) => controller.updateAccessibility(
              settings.copyWith(screenReaderPreferred: v),
            ),
          ),
          SwitchListTile(
            title: const Text('Speech Feedback'),
            value: settings.speechFeedbackEnabled,
            onChanged: (v) => controller.updateAccessibility(
              settings.copyWith(speechFeedbackEnabled: v),
            ),
          ),
          SwitchListTile(
            title: const Text('Audio Feedback'),
            value: settings.audioEnabled,
            onChanged: (v) => controller.updateAccessibility(
              settings.copyWith(audioEnabled: v),
            ),
          ),
          SwitchListTile(
            title: const Text('Braille-Compatible Content'),
            value: settings.brailleEnabled,
            onChanged: (v) => controller.updateAccessibility(
              settings.copyWith(
                brailleEnabled: v,
                preferredBrailleInput: v
                    ? (settings.refreshableBrailleDisplay
                        ? BrailleInputMode.refreshableDisplay
                        : BrailleInputMode.onScreenBraille)
                    : BrailleInputMode.none,
              ),
            ),
          ),
          SwitchListTile(
            title: const Text('Refreshable Braille Display'),
            value: settings.refreshableBrailleDisplay,
            onChanged: (v) => controller.updateAccessibility(
              settings.copyWith(
                refreshableBrailleDisplay: v,
                brailleEnabled: v ? true : settings.brailleEnabled,
              ),
            ),
          ),
          SwitchListTile(
            title: const Text('High-Contrast Dark Theme'),
            value: settings.highContrastEnabled,
            onChanged: (v) => controller.updateAccessibility(
              settings.copyWith(highContrastEnabled: v),
            ),
          ),
          const SizedBox(height: AppConstants.spaceMd),
          AccessibleButton(
            label: strings.isHindi ? 'भाषा बदलें' : 'Change Language',
            icon: Icons.translate,
            outlined: true,
            onPressed: () => context.pushNamed('language'),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          AccessibleButton(
            label: strings.isHindi
                ? 'विस्तृत सुगम्यता सेटअप'
                : 'Full Accessibility Setup',
            icon: Icons.accessibility_new,
            outlined: true,
            onPressed: () => context.pushNamed('accessibility'),
          ),
        ],
      ),
    );
  }
}
