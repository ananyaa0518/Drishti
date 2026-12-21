import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../data/repositories/drishti_scope.dart';
import '../../shared/components/components.dart';
import '../../shared/widgets/accessible_page_scaffold.dart';

class LanguageScreen extends StatelessWidget {
  const LanguageScreen({super.key});

  Future<void> _selectLanguage(BuildContext context, String languageCode) async {
    final controller = DrishtiScope.of(context);
    final profile = controller.activeProfile;
    if (profile != null) {
      await controller.updateProfile(
        profile.copyWith(preferredLanguage: languageCode),
      );
    }
    if (!context.mounted) return;
    context.pushNamed('accessibility');
  }

  @override
  Widget build(BuildContext context) {
    final activeLang = DrishtiScope.of(context).activeProfile?.preferredLanguage;
    return AccessiblePageScaffold(
      title: 'Language Selection',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Choose your preferred learning language.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: AppConstants.spaceLg),
          AccessibleButton(
            label: activeLang == AppConstants.languageEnglish
                ? 'English (India) — Selected'
                : 'English (India)',
            icon: Icons.translate,
            onPressed: () =>
                _selectLanguage(context, AppConstants.languageEnglish),
          ),
          const SizedBox(height: AppConstants.spaceMd),
          AccessibleButton(
            label: activeLang == AppConstants.languageHindi
                ? 'Hindi (हिन्दी) — Selected'
                : 'Hindi (हिन्दी)',
            icon: Icons.menu_book,
            outlined: activeLang != AppConstants.languageHindi,
            onPressed: () =>
                _selectLanguage(context, AppConstants.languageHindi),
          ),
        ],
      ),
    );
  }
}
