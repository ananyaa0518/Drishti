import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../data/repositories/drishti_scope.dart';
import '../../shared/components/components.dart';
import '../../shared/widgets/accessible_page_scaffold.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = DrishtiScope.of(context);
    final strings = controller.strings;
    final name = controller.activeProfile?.displayName ?? 'Friend';
    final textTheme = Theme.of(context).textTheme;

    return AccessiblePageScaffold(
      title: strings.homeTitle,
      actions: [
        IconButton(
          tooltip: strings.settingsTitle,
          icon: const Icon(Icons.settings),
          onPressed: () => context.pushNamed('settings'),
        ),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(strings.greeting(name), style: textTheme.headlineMedium),
          ),
          const SizedBox(height: AppConstants.spaceXs),
          Text(
            strings.isHindi
                ? 'आज आप क्या सीखना चाहते हैं?'
                : 'What would you like to learn today?',
            style: textTheme.bodyLarge,
          ),
          const SizedBox(height: AppConstants.spaceLg),
          VoiceButton(
            label: strings.isHindi ? 'आवाज़ से आदेश दें' : 'Speak a Command',
            onPressed: () async {
              final text = await controller.speechService.listenOnce(
                language: controller.accessibility.speechLanguage,
              );
              if (!context.mounted) return;
              AccessibleDialog.show(
                context,
                title: 'Voice Demo',
                message: 'Mock speech recognized: "$text"',
              );
            },
          ),
          const SizedBox(height: AppConstants.spaceLg),
          AccessibleButton(
            label: strings.isHindi ? 'विषय चुनें' : 'Choose a Subject',
            icon: Icons.school,
            onPressed: () => context.pushNamed('subjects'),
          ),
          const SizedBox(height: AppConstants.spaceMd),
          AccessibleButton(
            label: strings.isHindi ? 'AI ट्यूटर से पूछें' : 'Ask AI Tutor',
            icon: Icons.record_voice_over,
            outlined: true,
            onPressed: () => context.pushNamed('tutor'),
          ),
          const SizedBox(height: AppConstants.spaceMd),
          AccessibleButton(
            label: strings.isHindi ? 'मेरी प्रगति' : 'My Progress',
            icon: Icons.insights,
            outlined: true,
            onPressed: () => context.pushNamed('progress'),
          ),
          const SizedBox(height: AppConstants.spaceMd),
          AccessibleButton(
            label: strings.settingsTitle,
            icon: Icons.accessibility_new,
            outlined: true,
            onPressed: () => context.pushNamed('settings'),
          ),
        ],
      ),
    );
  }
}
