import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../shared/components/components.dart';
import '../../shared/widgets/accessible_page_scaffold.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AccessiblePageScaffold(
      title: AppConstants.appName,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: AppConstants.spaceLg),
          const Icon(Icons.hearing, size: 72),
          const SizedBox(height: AppConstants.spaceMd),
          Semantics(
            header: true,
            child: Text(
              'Welcome to Drishti',
              style: textTheme.displaySmall,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          Text(
            'A voice-first learning companion designed for young learners aged 6 to 10.',
            style: textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppConstants.spaceXl),
          AccessibleButton(
            label: 'Get Started',
            icon: Icons.play_arrow,
            onPressed: () => context.pushNamed('profileSetup'),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          AccessibleButton(
            label: 'Go to Home',
            icon: Icons.home,
            outlined: true,
            onPressed: () => context.goNamed('home'),
          ),
        ],
      ),
    );
  }
}
