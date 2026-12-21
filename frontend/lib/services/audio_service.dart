/// Contract for audio narration and earcon playback.
/// Phase 2 uses [MockAudioService]; a real implementation can wrap
/// `just_audio` and backend TTS streams later.
abstract class AudioService {
  bool get isPlaying;
  Future<void> playSpokenText(String spokenText, {String language = 'en-IN'});
  Future<void> playEarcon(String earconKey);
  Future<void> stop();
}

class MockAudioService implements AudioService {
  bool _isPlaying = false;
  String? lastSpokenText;
  String? lastEarconKey;

  @override
  bool get isPlaying => _isPlaying;

  @override
  Future<void> playSpokenText(
    String spokenText, {
    String language = 'en-IN',
  }) async {
    lastSpokenText = spokenText;
    _isPlaying = true;
  }

  @override
  Future<void> playEarcon(String earconKey) async {
    lastEarconKey = earconKey;
  }

  @override
  Future<void> stop() async {
    _isPlaying = false;
  }
}
