import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../data/models/child_profile.dart';
import '../../data/repositories/drishti_scope.dart';
import '../../shared/components/components.dart';
import '../../shared/widgets/accessible_page_scaffold.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _nameController = TextEditingController(text: 'Aarav');
  int _selectedAge = 8;
  String _selectedClass = 'Class 3';

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _saveAndContinue() async {
    final controller = DrishtiScope.of(context);
    final current = controller.activeProfile;
    final profile = ChildProfile(
      id: current?.id ?? '11111111-1111-4111-8111-111111111111',
      displayName: _nameController.text.trim().isEmpty
          ? 'Learner'
          : _nameController.text.trim(),
      age: _selectedAge,
      classLevel: _selectedClass,
      preferredLanguage:
          current?.preferredLanguage ?? AppConstants.languageEnglish,
      createdAt: current?.createdAt ?? DateTime.now().toUtc(),
    );
    await controller.updateProfile(profile);
    if (!mounted) return;
    context.pushNamed('language');
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AccessiblePageScaffold(
      title: 'Profile Setup',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Parent or educator assisted setup. Only minimal details are saved on this device.',
            style: textTheme.bodyLarge,
          ),
          const SizedBox(height: AppConstants.spaceLg),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Child Display Name',
              hintText: 'e.g., Aarav',
            ),
            textInputAction: TextInputAction.done,
          ),
          const SizedBox(height: AppConstants.spaceMd),
          DropdownButtonFormField<int>(
            initialValue: _selectedAge,
            decoration: const InputDecoration(labelText: 'Age'),
            items: [6, 7, 8, 9, 10]
                .map((age) => DropdownMenuItem(value: age, child: Text('$age years')))
                .toList(),
            onChanged: (value) => setState(() => _selectedAge = value ?? 8),
          ),
          const SizedBox(height: AppConstants.spaceMd),
          DropdownButtonFormField<String>(
            initialValue: _selectedClass,
            decoration: const InputDecoration(labelText: 'Class Level'),
            items: ['Class 1', 'Class 2', 'Class 3', 'Class 4', 'Class 5']
                .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                .toList(),
            onChanged: (value) =>
                setState(() => _selectedClass = value ?? 'Class 3'),
          ),
          const SizedBox(height: AppConstants.spaceXl),
          AccessibleButton(
            label: 'Save & Choose Language',
            icon: Icons.arrow_forward,
            onPressed: _saveAndContinue,
          ),
        ],
      ),
    );
  }
}
