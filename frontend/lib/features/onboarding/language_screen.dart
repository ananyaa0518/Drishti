import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../data/repositories/drishti_scope.dart';
import '../../shared/widgets/accessible_page_scaffold.dart';

/// Screen 3 of F2 Onboarding: Accessible Hindi & English language selection.
class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key});

  Future<void> _selectAndContinue(
    BuildContext context,
    String languageCode,
  ) async {
    final controller = DrishtiScope.of(context);
    await controller.updateLanguage(languageCode);
    await controller.updateAccessibility(
      controller.accessibility.copyWith(speechLanguage: languageCode),
    );
    if (!context.mounted) return;
    if (controller.isReturningUser && context.canPop()) {
      context.pop();
    } else {
      context.pushNamed('accessibility');
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = DrishtiScope.of(context);
    final strings = controller.strings;
    final activeLang = controller.preferredLanguage;

    return AccessiblePageScaffold(
      title: strings.languageTitle,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            strings.languageSubtitle,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: AppConstants.spaceLg),
          _LanguageOptionCard(
            title: 'English (India)',
            subtitle: 'Use English labels and voice prompts',
            selected: activeLang == AppConstants.languageEnglish,
            onTap: () => _selectAndContinue(
              context,
              AppConstants.languageEnglish,
            ),
          ),
          const SizedBox(height: AppConstants.spaceMd),
          _LanguageOptionCard(
            title: 'Hindi (हिन्दी)',
            subtitle: 'हिन्दी लेबल और आवाज निर्देशों का उपयोग करें',
            selected: activeLang == AppConstants.languageHindi,
            onTap: () => _selectAndContinue(
              context,
              AppConstants.languageHindi,
            ),
          ),
        ],
      ),
    );
  }
}

class _LanguageOptionCard extends StatelessWidget {
  const _LanguageOptionCard({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      selected: selected,
      label: selected ? '$title, selected' : title,
      hint: 'Double tap to select $title',
      excludeSemantics: true,
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
          onTap: onTap,
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(minHeight: AppConstants.largeTouchTarget),
            child: Padding(
              padding: const EdgeInsets.all(AppConstants.spaceMd),
              child: Row(
                children: [
                  Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    size: 28,
                  ),
                  const SizedBox(width: AppConstants.spaceMd),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: textTheme.titleLarge),
                        const SizedBox(height: AppConstants.spaceXs),
                        Text(subtitle, style: textTheme.bodyMedium),
                      ],
                    ),
                  ),
                  if (selected)
                    const Chip(label: Text('Selected')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
