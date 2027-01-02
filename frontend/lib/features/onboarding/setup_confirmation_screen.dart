import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../data/repositories/drishti_scope.dart';
import '../../services/learning_audio_controller.dart';
import '../../shared/components/components.dart';
import '../../shared/widgets/accessible_page_scaffold.dart';

/// Screen 5 of F2 Onboarding: Friendly summary and centralized audio
/// confirmation via [LearningAudioController].
class SetupConfirmationScreen extends StatefulWidget {
  const SetupConfirmationScreen({super.key});

  @override
  State<SetupConfirmationScreen> createState() =>
      _SetupConfirmationScreenState();
}

class _SetupConfirmationScreenState extends State<SetupConfirmationScreen> {
  LearningAudioController? _audioController;
  bool _isPlaying = false;
  bool _autoPlayed = false;

  void _onAudioStateChanged() {
    if (!mounted || _audioController == null) return;
    final playing = _audioController!.isPlaying &&
        _audioController!.activeMode == 'setup_confirm';
    if (_isPlaying != playing) {
      setState(() => _isPlaying = playing);
    }
  }

  String _summarySpoken(DrishtiController controller) {
    final profile = controller.activeProfile;
    final settings = controller.accessibility;
    final strings = controller.strings;
    final nickname = profile?.displayName ?? 'Learner';
    final langLabel = strings.languageDisplayName;
    return strings.isHindi
        ? 'बढ़िया $nickname! आपकी भाषा $langLabel है। बोलने की गति ${settings.speechSpeed.toStringAsFixed(1)} है। अब दृष्टि के साथ सीखना शुरू करने के लिए तैयार हैं!'
        : 'All set, $nickname! Your language is $langLabel. Speech speed is ${settings.speechSpeed.toStringAsFixed(1)}x. You are ready to start learning with Drishti!';
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final audioCtrl = DrishtiScope.of(context).audioController;
    if (_audioController != audioCtrl) {
      _audioController?.removeListener(_onAudioStateChanged);
      _audioController = audioCtrl;
      _audioController!.addListener(_onAudioStateChanged);
    }

    if (!_autoPlayed) {
      _autoPlayed = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _playConfirmation(force: false);
      });
    }
  }

  Future<void> _playConfirmation({required bool force}) async {
    if (!mounted) return;
    final controller = DrishtiScope.of(context);
    final settings = controller.accessibility;
    await controller.audioController.playLessonNarration(
      sourceKey: 'onboarding:confirm',
      spokenText: _summarySpoken(controller),
      mode: 'setup_confirm',
      language: settings.speechLanguage,
      speechSpeed: settings.speechSpeed,
      force: force,
    );
  }

  @override
  void dispose() {
    _audioController?.removeListener(_onAudioStateChanged);
    _audioController?.stop(onlyIfMode: 'setup_confirm');
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = DrishtiScope.of(context);
    final profile = controller.activeProfile;
    final settings = controller.accessibility;
    final strings = controller.strings;
    final textTheme = Theme.of(context).textTheme;

    final nickname = profile?.displayName ?? 'Learner';
    final langLabel = strings.languageDisplayName;
    final summarySpoken = _summarySpoken(controller);

    return AccessiblePageScaffold(
      title: strings.setupConfirmationTitle,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ExcludeSemantics(child: Icon(Icons.check_circle, size: 64)),
          const SizedBox(height: AppConstants.spaceSm),
          Semantics(
            header: true,
            child: Text(
              strings.isHindi ? 'सब तैयार है, $nickname!' : 'All set, $nickname!',
              style: textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: AppConstants.spaceMd),
          AudioPlayer(
            title: strings.isHindi ? 'पुष्टि सुनें' : 'Hear Confirmation',
            isPlaying: _isPlaying,
            accessibleSummary: summarySpoken,
            onTogglePlay: () {
              if (_isPlaying) {
                _audioController?.stop(onlyIfMode: 'setup_confirm');
              } else {
                _playConfirmation(force: true);
              }
            },
            onRepeat: () => _playConfirmation(force: true),
          ),
          const SizedBox(height: AppConstants.spaceMd),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppConstants.spaceMd),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.isHindi ? 'प्रोफ़ाइल सारांश' : 'Setup Summary',
                    style: textTheme.titleLarge,
                  ),
                  const Divider(),
                  _SummaryRow(
                    label: strings.nicknameLabel,
                    value: nickname,
                  ),
                  _SummaryRow(
                    label: strings.isHindi ? 'भाषा' : 'Preferred Language',
                    value: langLabel,
                  ),
                  _SummaryRow(
                    label: strings.isHindi
                        ? 'स्क्रीन-रीडर प्राथमिकता'
                        : 'Screen-Reader Layout',
                    value: settings.screenReaderPreferred ? 'On' : 'Off',
                  ),
                  _SummaryRow(
                    label: strings.isHindi ? 'बोलकर प्रतिक्रिया' : 'Speech Feedback',
                    value: settings.speechFeedbackEnabled ? 'On' : 'Off',
                  ),
                  _SummaryRow(
                    label: strings.isHindi ? 'बोलने की गति' : 'Speech Speed',
                    value: '${settings.speechSpeed.toStringAsFixed(2)}x',
                  ),
                  _SummaryRow(
                    label: strings.isHindi ? 'ऑडियो संकेत' : 'Audio Feedback',
                    value: settings.audioEnabled ? 'On' : 'Off',
                  ),
                  _SummaryRow(
                    label: strings.isHindi ? 'ब्रेल सामग्री' : 'Braille Content',
                    value: settings.brailleEnabled ? 'On' : 'Off',
                  ),
                  _SummaryRow(
                    label: strings.isHindi
                        ? 'रिफ्रेशेबल ब्रेल डिस्प्ले'
                        : 'Refreshable Braille Display',
                    value: settings.refreshableBrailleDisplay ? 'On' : 'Off',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppConstants.spaceXl),
          AccessibleButton(
            label: strings.continueToDrishti,
            icon: Icons.home,
            onPressed: () async {
              await controller.completeOnboarding();
              if (!context.mounted) return;
              context.goNamed('home');
            },
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppConstants.spaceXs),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
            ),
            Text(value, style: Theme.of(context).textTheme.titleMedium),
          ],
        ),
      ),
    );
  }
}
