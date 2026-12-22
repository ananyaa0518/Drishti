import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/accessibility/accessibility_settings.dart';
import '../../core/constants/app_constants.dart';
import '../../data/repositories/drishti_scope.dart';
import '../../shared/components/components.dart';
import '../../shared/widgets/accessible_page_scaffold.dart';

/// Screen 4 of F2 Onboarding: Accessibility preferences.
/// Clearly clarifies that Android TalkBack and Braille displays are controlled
/// by OS/device settings.
class AccessibilitySetupScreen extends StatelessWidget {
  const AccessibilitySetupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = DrishtiScope.of(context);
    final settings = controller.accessibility;
    final strings = controller.strings;
    final textTheme = Theme.of(context).textTheme;

    return AccessiblePageScaffold(
      title: strings.accessibilityTitle,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppConstants.spaceMd),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline, size: 24),
                  const SizedBox(width: AppConstants.spaceSm),
                  Expanded(
                    child: Text(
                      strings.isHindi
                          ? 'TalkBack Android सिस्टम सेटिंग्स द्वारा नियंत्रित होता है। दृष्टि इसे स्वयं चालू या बंद नहीं कर सकता।'
                          : 'TalkBack is controlled in Android system settings. Drishti optimizes layouts for screen readers but cannot turn TalkBack on or off.',
                      style: textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppConstants.spaceMd),
          SwitchListTile(
            title: Text(
              strings.isHindi
                  ? 'स्क्रीन-रीडर अनुकूल लेआउट'
                  : 'Screen-Reader Preference',
            ),
            subtitle: Text(
              strings.isHindi
                  ? 'TalkBack उपयोग के लिए सरल लेबल और फोकस क्रम'
                  : 'Prefer clear labels and predictable focus order',
            ),
            value: settings.screenReaderPreferred,
            onChanged: (v) => controller.updateAccessibility(
              settings.copyWith(screenReaderPreferred: v),
            ),
          ),
          SwitchListTile(
            title: Text(
              strings.isHindi ? 'बोलकर प्रतिक्रिया (TTS)' : 'Speech Feedback',
            ),
            subtitle: Text(
              strings.isHindi
                  ? 'पाठ और संकेतों को जोर से पढ़ें'
                  : 'Speak lesson prompts and feedback aloud',
            ),
            value: settings.speechFeedbackEnabled,
            onChanged: (v) => controller.updateAccessibility(
              settings.copyWith(speechFeedbackEnabled: v),
            ),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          DropdownButtonFormField<String>(
            initialValue: settings.speechLanguage,
            decoration: InputDecoration(
              labelText: strings.isHindi
                  ? 'बोलने की पसंदीदा भाषा'
                  : 'Preferred Speech Language',
            ),
            items: const [
              DropdownMenuItem(
                value: AppConstants.languageEnglish,
                child: Text('English (India)'),
              ),
              DropdownMenuItem(
                value: AppConstants.languageHindi,
                child: Text('Hindi (हिन्दी)'),
              ),
            ],
            onChanged: (v) {
              if (v == null) return;
              controller.updateAccessibility(
                settings.copyWith(speechLanguage: v),
              );
            },
          ),
          const SizedBox(height: AppConstants.spaceMd),
          Text(
            strings.isHindi
                ? 'बोलने की गति: ${settings.speechSpeed.toStringAsFixed(2)}x'
                : 'Speech Speed: ${settings.speechSpeed.toStringAsFixed(2)}x',
            style: textTheme.titleMedium,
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
          SwitchListTile(
            title: Text(
              strings.isHindi ? 'ऑडियो संकेत (Earcons)' : 'Audio Feedback',
            ),
            subtitle: Text(
              strings.isHindi
                  ? 'सही उत्तर और नेविगेशन के लिए हल्की ध्वनियाँ'
                  : 'Play gentle earcons for navigation and answers',
            ),
            value: settings.audioEnabled,
            onChanged: (v) => controller.updateAccessibility(
              settings.copyWith(audioEnabled: v),
            ),
          ),
          SwitchListTile(
            title: Text(
              strings.isHindi
                  ? 'ब्रेल-अनुकूल सामग्री'
                  : 'Braille-Compatible Content',
            ),
            subtitle: Text(
              strings.isHindi
                  ? 'स्पष्ट और संरचित पाठ प्राथमिकता'
                  : 'Prefer structured text formatted for Braille reading',
            ),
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
            title: Text(
              strings.isHindi
                  ? 'रिफ्रेशेबल ब्रेल डिस्प्ले'
                  : 'Refreshable Braille Display',
            ),
            subtitle: Text(
              strings.isHindi
                  ? 'संगत OS और डिवाइस क्षमताओं पर निर्भर करता है'
                  : 'Relies on compatible OS and connected device capabilities',
            ),
            value: settings.refreshableBrailleDisplay,
            onChanged: (v) => controller.updateAccessibility(
              settings.copyWith(
                refreshableBrailleDisplay: v,
                brailleEnabled: v ? true : settings.brailleEnabled,
                preferredBrailleInput: v
                    ? BrailleInputMode.refreshableDisplay
                    : (settings.brailleEnabled
                        ? BrailleInputMode.onScreenBraille
                        : BrailleInputMode.none),
              ),
            ),
          ),
          SwitchListTile(
            title: Text(
              strings.isHindi
                  ? 'हाई-कंट्रास्ट डार्क थीम'
                  : 'High-Contrast Dark Theme',
            ),
            subtitle: Text(
              strings.isHindi
                  ? 'कम दृष्टि के लिए स्पष्ट कंट्रास्ट'
                  : 'Strong contrast colors for low-vision legibility',
            ),
            value: settings.highContrastEnabled,
            onChanged: (v) => controller.updateAccessibility(
              settings.copyWith(highContrastEnabled: v),
            ),
          ),
          const SizedBox(height: AppConstants.spaceLg),
          AccessibleButton(
            label: strings.isHindi ? 'समीक्षा करें' : 'Review Setup',
            icon: Icons.check_circle_outline,
            onPressed: () {
              if (controller.isReturningUser && context.canPop()) {
                context.pop();
              } else {
                context.pushNamed('setupConfirmation');
              }
            },
          ),
        ],
      ),
    );
  }
}
