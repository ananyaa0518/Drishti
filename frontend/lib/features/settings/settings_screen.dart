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

    return AccessiblePageScaffold(
      title: 'Settings & Accessibility',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.person),
              title: Text(profile?.displayName ?? 'No profile set'),
              subtitle: Text(
                '${profile?.classLevel ?? ''} • Language: ${profile?.preferredLanguage ?? AppConstants.languageEnglish}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.pushNamed('profileSetup'),
            ),
          ),
          const SizedBox(height: AppConstants.spaceMd),
          SwitchListTile(
            title: const Text('High-Contrast Dark Theme'),
            value: settings.highContrastEnabled,
            onChanged: (v) => controller.updateAccessibility(
              settings.copyWith(highContrastEnabled: v),
            ),
          ),
          SwitchListTile(
            title: const Text('Audio Guidance'),
            value: settings.audioEnabled,
            onChanged: (v) => controller.updateAccessibility(
              settings.copyWith(audioEnabled: v),
            ),
          ),
          SwitchListTile(
            title: const Text('Braille Support'),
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
          const SizedBox(height: AppConstants.spaceMd),
          AccessibleButton(
            label: 'Change Language',
            icon: Icons.translate,
            outlined: true,
            onPressed: () => context.pushNamed('language'),
          ),
        ],
      ),
    );
  }
}
