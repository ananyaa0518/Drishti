import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../data/repositories/drishti_scope.dart';
import '../../shared/components/components.dart';
import '../../shared/widgets/accessible_page_scaffold.dart';

class TutorScreen extends StatefulWidget {
  const TutorScreen({super.key});

  @override
  State<TutorScreen> createState() => _TutorScreenState();
}

class _TutorScreenState extends State<TutorScreen> {
  final _questionController = TextEditingController();
  final List<String> _messages = [
    'Tutor: Hello! Ask me anything about your lesson.',
  ];

  @override
  void dispose() {
    _questionController.dispose();
    super.dispose();
  }

  void _sendMockQuestion(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    setState(() {
      _messages.add('You: $trimmed');
      _messages.add(
        'Tutor (mock): Great question! Let us think about it step by step together.',
      );
      _questionController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = DrishtiScope.of(context);
    return AccessiblePageScaffold(
      title: 'AI Tutor (Mock)',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final msg in _messages) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppConstants.spaceMd),
                child: Text(msg, style: Theme.of(context).textTheme.bodyLarge),
              ),
            ),
            const SizedBox(height: AppConstants.spaceSm),
          ],
          const SizedBox(height: AppConstants.spaceMd),
          TextField(
            controller: _questionController,
            decoration: const InputDecoration(
              labelText: 'Ask a question',
              hintText: 'Type or use voice below',
            ),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          AccessibleButton(
            label: 'Send Question',
            icon: Icons.send,
            onPressed: () => _sendMockQuestion(_questionController.text),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          VoiceButton(
            label: 'Ask by Voice',
            onPressed: () async {
              final text = await controller.speechService.listenOnce();
              _sendMockQuestion(text);
            },
          ),
        ],
      ),
    );
  }
}
