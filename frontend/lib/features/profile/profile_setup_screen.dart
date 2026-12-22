import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../data/models/child_profile.dart';
import '../../data/repositories/drishti_scope.dart';
import '../../shared/components/components.dart';
import '../../shared/widgets/accessible_page_scaffold.dart';

/// Screen 2 of F2 Onboarding: Local child profile setup (no login, minimal PII).
class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nicknameController = TextEditingController();
  int _selectedAge = 8;
  String _selectedClass = 'Class 3';
  bool _loadedExisting = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loadedExisting) {
      final existing = DrishtiScope.of(context).activeProfile;
      if (existing != null) {
        _nicknameController.text = existing.displayName;
        _selectedAge = existing.age.clamp(6, 10);
        _selectedClass = existing.classLevel;
      }
      _loadedExisting = true;
    }
  }

  @override
  void dispose() {
    _nicknameController.dispose();
    super.dispose();
  }

  Future<void> _saveAndContinue() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final controller = DrishtiScope.of(context);
    final current = controller.activeProfile;
    final profile = ChildProfile(
      id: current?.id ?? 'local-demo-child-1',
      displayName: _nicknameController.text.trim(),
      age: _selectedAge,
      classLevel: _selectedClass,
      preferredLanguage: controller.preferredLanguage,
      createdAt: current?.createdAt ?? DateTime.now().toUtc(),
    );

    await controller.updateProfile(profile);
    if (!mounted) return;
    if (controller.isReturningUser && context.canPop()) {
      context.pop();
    } else {
      context.pushNamed('language');
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = DrishtiScope.of(context).strings;
    final textTheme = Theme.of(context).textTheme;

    return AccessiblePageScaffold(
      title: strings.profileSetupTitle,
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(strings.profileSetupSubtitle, style: textTheme.bodyLarge),
            const SizedBox(height: AppConstants.spaceLg),
            Semantics(
              label: strings.nicknameLabel,
              hint: 'Enter a short nickname for the child, between 2 and 30 letters',
              child: TextFormField(
                controller: _nicknameController,
                decoration: InputDecoration(
                  labelText: strings.nicknameLabel,
                  hintText: strings.isHindi ? 'जैसे: आरव' : 'e.g., Aarav',
                ),
                textInputAction: TextInputAction.done,
                validator: (value) {
                  final trimmed = (value ?? '').trim();
                  if (trimmed.isEmpty) {
                    return strings.isHindi
                        ? 'कृपया बच्चे का उपनाम लिखें।'
                        : 'Please enter a child nickname.';
                  }
                  if (trimmed.length < 2) {
                    return strings.isHindi
                        ? 'उपनाम कम से कम 2 अक्षरों का होना चाहिए।'
                        : 'Nickname must be at least 2 characters.';
                  }
                  if (trimmed.length > 30) {
                    return strings.isHindi
                        ? 'उपनाम 30 अक्षरों से कम होना चाहिए।'
                        : 'Nickname must be 30 characters or fewer.';
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(height: AppConstants.spaceMd),
            Semantics(
              label: strings.ageLabel,
              child: DropdownButtonFormField<int>(
                initialValue: _selectedAge,
                decoration: InputDecoration(labelText: strings.ageLabel),
                items: [6, 7, 8, 9, 10]
                    .map(
                      (age) => DropdownMenuItem(
                        value: age,
                        child: Text(
                          strings.isHindi ? '$age वर्ष' : '$age years',
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _selectedAge = value ?? 8),
              ),
            ),
            const SizedBox(height: AppConstants.spaceMd),
            Semantics(
              label: strings.classLabel,
              child: DropdownButtonFormField<String>(
                initialValue: _selectedClass,
                decoration: InputDecoration(labelText: strings.classLabel),
                items: ['Class 1', 'Class 2', 'Class 3', 'Class 4', 'Class 5']
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (value) =>
                    setState(() => _selectedClass = value ?? 'Class 3'),
              ),
            ),
            const SizedBox(height: AppConstants.spaceXl),
            AccessibleButton(
              label: strings.saveAndContinue,
              icon: Icons.arrow_forward,
              onPressed: _saveAndContinue,
            ),
          ],
        ),
      ),
    );
  }
}
