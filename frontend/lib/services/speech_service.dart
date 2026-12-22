/// Contract for voice input / speech-to-text.
/// Phase 2 uses [MockSpeechService]; no external STT APIs are called.
abstract class SpeechService {
  bool get isListening;
  Future<String> listenOnce({String language = 'en-IN'});
  Future<void> stopListening();
}

class MockSpeechService implements SpeechService {
  bool _isListening = false;

  @override
  bool get isListening => _isListening;

  @override
  Future<String> listenOnce({String language = 'en-IN'}) async {
    _isListening = true;
    await Future<void>.delayed(const Duration(milliseconds: 250));
    _isListening = false;
    return language == 'hi-IN' ? 'आगे बढ़ो' : 'next step';
  }

  @override
  Future<void> stopListening() async {
    _isListening = false;
  }
}
