import '../../core/constants/app_constants.dart';

/// Abstraction for microphone activation, listening, and transcription.
/// Replace [MockVoiceInteractionService] with real STT/TTS providers in a later
/// phase without modifying the Tutor UI.
abstract class VoiceInteractionService {
  bool get isListening;
  Future<String?> captureMockTranscript({
    required String sampleQuestion,
    String language = AppConstants.languageEnglish,
    Duration listeningDelay = const Duration(milliseconds: 150),
  });
  Future<void> cancel();
}

/// Mock implementation that simulates listening and returns a caller-provided
/// sample transcript. Never pretends real microphone STT occurred.
class MockVoiceInteractionService implements VoiceInteractionService {
  bool _isListening = false;

  @override
  bool get isListening => _isListening;

  @override
  Future<String?> captureMockTranscript({
    required String sampleQuestion,
    String language = AppConstants.languageEnglish,
    Duration listeningDelay = const Duration(milliseconds: 150),
  }) async {
    _isListening = true;
    await Future<void>.delayed(listeningDelay);
    if (!_isListening) return null;
    _isListening = false;
    return sampleQuestion;
  }

  @override
  Future<void> cancel() async {
    _isListening = false;
  }
}
