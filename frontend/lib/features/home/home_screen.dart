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
    final name = controller.activeProfile?.displayName ?? 'Friend';
    final textTheme = Theme.of(context).textTheme;

    return AccessiblePageScaffold(
      title: 'Drishti Home',
      actions: [
        IconButton(
          tooltip: 'Settings',
          icon: const Icon(Icons.settings),
          onPressed: () => context.pushNamed('settings'),
        ),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text('Hello, $name!', style: textTheme.headlineMedium),
          ),
          const SizedBox(height: AppConstants.spaceXs),
          Text(
            'What would you like to learn today?',
            style: textTheme.bodyLarge,
          ),
          const SizedBox(height: AppConstants.spaceLg),
          VoiceButton(
            label: 'Speak a Command',
            onPressed: () async {
              final text = await controller.speechService.listenOnce();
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
            label: 'Choose a Subject',
            icon: Icons.school,
            onPressed: () => context.pushNamed('subjects'),
          ),
          const SizedBox(height: AppConstants.spaceMd),
          AccessibleButton(
            label: 'Ask AI Tutor',
            icon: Icons.record_voice_over,
            outlined: true,
            onPressed: () => context.pushNamed('tutor'),
          ),
          const SizedBox(height: AppConstants.spaceMd),
          AccessibleButton(
            label: 'My Progress',
            icon: Icons.insights,
            outlined: true,
            onPressed: () => context.pushNamed('progress'),
          ),
          const SizedBox(height: AppConstants.spaceMd),
          AccessibleButton(
            label: 'Settings & Accessibility',
            icon: Icons.accessibility_new,
            outlined: true,
            onPressed: () => context.pushNamed('settings'),
          ),
        ],
      ),
    );
  }
}
