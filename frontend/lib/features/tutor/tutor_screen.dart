import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../data/repositories/drishti_scope.dart';
import '../../services/voice_interaction_service.dart';
import '../../shared/components/components.dart';
import '../../shared/widgets/accessible_page_scaffold.dart';
import 'mock_tutor_service.dart';
import 'tutor_models.dart';

/// F5 Accessible Mock AI Tutor screen.
/// Supports simulated microphone activation, suggested questions, accessible
/// typed input, live-region interaction state announcements, replay, and
/// context-preserving Close Tutor navigation.
class TutorScreen extends StatefulWidget {
  const TutorScreen({
    super.key,
    this.tutorContext,
    this.tutorService,
    this.voiceService,
  });

  final TutorContext? tutorContext;
  final TutorService? tutorService;
  final VoiceInteractionService? voiceService;

  @override
  State<TutorScreen> createState() => _TutorScreenState();
}

class _TutorScreenState extends State<TutorScreen> {
  final _questionController = TextEditingController();
  late final TutorService _tutorService;
  late final VoiceInteractionService _voiceService;

  TutorInteractionState _state = TutorInteractionState.idle;
  String? _lastQuestion;
  TutorReply? _lastReply;

  @override
  void initState() {
    super.initState();
    _tutorService = widget.tutorService ?? MockTutorService();
    _voiceService = widget.voiceService ?? MockVoiceInteractionService();
  }

  @override
  void dispose() {
    _questionController.dispose();
    _voiceService.cancel();
    super.dispose();
  }

  Future<void> _submitQuestion(String rawQuestion) async {
    final question = rawQuestion.trim();
    if (question.isEmpty) return;

    final controller = DrishtiScope.of(context);
    final language = controller.preferredLanguage;

    setState(() {
      _state = TutorInteractionState.processing;
      _lastQuestion = question;
      _questionController.clear();
    });

    final reply = await _tutorService.ask(
      question: question,
      lessonId: widget.tutorContext?.lessonId,
      language: language,
    );

    if (!mounted) return;
    setState(() {
      _lastReply = reply;
      _state = TutorInteractionState.responding;
    });
    await controller.audioService.playSpokenText(
      reply.spokenText,
      language: language,
    );
  }

  Future<void> _simulateVoiceAsk() async {
    final controller = DrishtiScope.of(context);
    final language = controller.preferredLanguage;
    final suggestions = _tutorService.getSuggestedQuestions(
      lessonId: widget.tutorContext?.lessonId,
      language: language,
    );
    final sample = suggestions.isNotEmpty ? suggestions.first : 'What is evaporation?';

    setState(() => _state = TutorInteractionState.listening);
    final transcript = await _voiceService.captureMockTranscript(
      sampleQuestion: sample,
      language: language,
    );
    if (!mounted || transcript == null) {
      if (mounted) setState(() => _state = TutorInteractionState.idle);
      return;
    }
    await _submitQuestion(transcript);
  }

  void _resetForAnotherQuestion() {
    setState(() {
      _state = TutorInteractionState.idle;
      _lastQuestion = null;
      _lastReply = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = DrishtiScope.of(context);
    final language = controller.preferredLanguage;
    final suggestions = _tutorService.getSuggestedQuestions(
      lessonId: widget.tutorContext?.lessonId,
      language: language,
    );
    final textTheme = Theme.of(context).textTheme;
    final ctx = widget.tutorContext;

    return AccessiblePageScaffold(
      title: 'Drishti Tutor (Mock)',
      actions: [
        IconButton(
          tooltip: 'Close Tutor',
          icon: const Icon(Icons.close),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.goNamed('home');
            }
          },
        ),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppConstants.spaceMd),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      'Hello! I am your Drishti learning helper.',
                      style: textTheme.titleLarge,
                    ),
                  ),
                  const SizedBox(height: AppConstants.spaceXs),
                  Text(
                    ctx?.lessonTitle != null
                        ? 'We are talking about: ${ctx!.lessonTitle}'
                        : 'Ask a question about your lesson using voice simulation or typing.',
                    style: textTheme.bodyLarge,
                  ),
                  const SizedBox(height: AppConstants.spaceXs),
                  Text(
                    'Mock prototype: Voice input, transcription, and replies are simulated locally. No external AI or STT/TTS services are connected.',
                    style: textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppConstants.spaceMd),
          Semantics(
            liveRegion: true,
            label: 'Tutor status: ${_state.statusLabel}',
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(AppConstants.spaceSm),
                child: Row(
                  children: [
                    Icon(
                      _state == TutorInteractionState.listening
                          ? Icons.graphic_eq
                          : (_state == TutorInteractionState.processing
                              ? Icons.hourglass_top
                              : Icons.record_voice_over),
                      size: 24,
                    ),
                    const SizedBox(width: AppConstants.spaceSm),
                    Expanded(
                      child: Text(
                        _state.statusLabel,
                        style: textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppConstants.spaceMd),
          VoiceButton(
            label: _state == TutorInteractionState.listening
                ? 'Listening...'
                : 'Ask Tutor by Voice (Mock)',
            isListening: _state == TutorInteractionState.listening,
            semanticHint:
                'Simulates microphone listening with a sample lesson question',
            onPressed: _state == TutorInteractionState.listening ||
                    _state == TutorInteractionState.processing
                ? null
                : _simulateVoiceAsk,
          ),
          const SizedBox(height: AppConstants.spaceLg),
          if (_lastReply != null) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppConstants.spaceMd),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_lastQuestion != null) ...[
                      Text('You asked: $_lastQuestion', style: textTheme.titleMedium),
                      const SizedBox(height: AppConstants.spaceXs),
                    ],
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        _lastReply!.accessibleText,
                        style: textTheme.bodyLarge,
                      ),
                    ),
                    const SizedBox(height: AppConstants.spaceMd),
                    AccessibleButton(
                      label: 'Replay Response (Mock Audio)',
                      icon: Icons.replay,
                      outlined: true,
                      onPressed: () => controller.audioService.playSpokenText(
                        _lastReply!.spokenText,
                        language: _lastReply!.language,
                      ),
                    ),
                    const SizedBox(height: AppConstants.spaceSm),
                    AccessibleButton(
                      label: 'Ask Another Question',
                      icon: Icons.add_comment,
                      outlined: true,
                      onPressed: _resetForAnotherQuestion,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppConstants.spaceLg),
          ],
          Text('Suggested Questions', style: textTheme.titleMedium),
          const SizedBox(height: AppConstants.spaceXs),
          for (final q in suggestions) ...[
            AccessibleButton(
              label: q,
              icon: Icons.help_outline,
              outlined: true,
              onPressed: () => _submitQuestion(q),
            ),
            const SizedBox(height: AppConstants.spaceXs),
          ],
          const SizedBox(height: AppConstants.spaceMd),
          Text('Or Type Your Question', style: textTheme.titleMedium),
          const SizedBox(height: AppConstants.spaceXs),
          Semantics(
            label: 'Type your question for the tutor',
            child: TextField(
              controller: _questionController,
              decoration: const InputDecoration(
                labelText: 'Type a question',
                hintText: 'e.g., What is evaporation?',
              ),
              textInputAction: TextInputAction.send,
              onSubmitted: _submitQuestion,
            ),
          ),
          const SizedBox(height: AppConstants.spaceSm),
          AccessibleButton(
            label: 'Send Question',
            icon: Icons.send,
            onPressed: () => _submitQuestion(_questionController.text),
          ),
          const SizedBox(height: AppConstants.spaceLg),
          AccessibleButton(
            label: 'Close Tutor',
            icon: Icons.close,
            outlined: true,
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.goNamed('home');
              }
            },
          ),
        ],
      ),
    );
  }
}
