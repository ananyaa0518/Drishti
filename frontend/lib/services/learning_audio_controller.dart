import 'package:flutter/foundation.dart';

import 'audio_service.dart';

/// Priority levels for Drishti's educational audio.
/// Higher priority safely interrupts/pauses lower-priority Drishti playback.
enum AudioPriority {
  other(0),
  lesson(1),
  tutor(2);

  const AudioPriority(this.weight);
  final int weight;
}

/// Centralized audio coordinator for Drishti.
///
/// Wraps the existing [AudioService] (no duplicate TTS/player services) and
/// guarantees:
/// - Single active Drishti audio track at any time.
/// - Priority preemption: AI Tutor (2) > Lesson narration (1) > Other (0).
/// - Deduplication via [sourceKey] so widget rebuilds never restart narration.
/// - Stale-request cancellation via monotonic [_requestToken] during rapid nav.
/// - Safe lifecycle stop/pause/resume/replay.
///
/// Note on Android TalkBack: Android does NOT allow third-party apps to
/// globally mute or suppress TalkBack. This controller coordinates *Drishti's*
/// audio priority and focus (`audio_session`), while screens keep educational
/// text accessible without attaching redundant `liveRegion: true` on long
/// passages that Drishti TTS is already speaking.
class LearningAudioController extends ChangeNotifier {
  LearningAudioController(this._audioService) {
    _audioService.onPlaybackStateChanged = _handleUnderlyingPlaybackChange;
  }

  final AudioService _audioService;

  AudioPriority _activePriority = AudioPriority.other;
  String? _activeSourceKey;
  String? _activeMode;
  bool _isPlaying = false;
  bool _isRequesting = false;
  int _requestToken = 0;
  String? _lastError;
  final Set<String> _playedKeys = {};

  AudioPriority get activePriority => _activePriority;
  String? get activeSourceKey => _activeSourceKey;
  String? get activeMode => _activeMode;
  bool get isPlaying => _isPlaying;
  bool get isRequesting => _isRequesting;
  String? get lastError => _lastError;

  /// Returns `true` while Drishti TTS is actively playing audio for [mode]
  /// (and optional [sourceKey]). Used by `NarrationManagedContent` so TalkBack
  /// does not read the same educational passage simultaneously.
  bool isNarrating({required String mode, String? sourceKey}) {
    if (!_isPlaying) return false;
    if (_activeMode != mode) return false;
    if (sourceKey != null && _activeSourceKey != sourceKey) return false;
    return true;
  }

  void _handleUnderlyingPlaybackChange(bool playing) {
    if (_isPlaying != playing) {
      _isPlaying = playing;
      if (!playing && _activePriority == AudioPriority.tutor) {
        _activePriority = AudioPriority.other;
      }
      notifyListeners();
    }
  }

  /// Plays lesson/activity narration **once** per [sourceKey] unless [force]
  /// is true (e.g., explicit user Replay). Never interrupts active AI Tutor audio.
  Future<AudioPlaybackResult?> playLessonNarration({
    required String sourceKey,
    required String spokenText,
    String mode = 'listen',
    String language = 'en-IN',
    double speechSpeed = 1.0,
    bool force = false,
  }) async {
    if (!force && _playedKeys.contains(sourceKey)) {
      return null;
    }
    if (!force && _isPlaying && _activePriority.weight > AudioPriority.lesson.weight) {
      return null;
    }

    _playedKeys.add(sourceKey);
    return _play(
      sourceKey: sourceKey,
      priority: AudioPriority.lesson,
      mode: mode,
      run: () => _audioService.playSpokenText(
        spokenText,
        language: language,
        speechSpeed: speechSpeed,
      ),
    );
  }

  /// High-priority AI Tutor playback via standalone TTS synthesis.
  /// Always preempts lower-priority lesson narration.
  Future<AudioPlaybackResult> playTutorText({
    required String sourceKey,
    required String spokenText,
    String language = 'en-IN',
    double speechSpeed = 1.0,
  }) {
    return _play(
      sourceKey: sourceKey,
      priority: AudioPriority.tutor,
      mode: 'tutor',
      run: () => _audioService.playSpokenText(
        spokenText,
        language: language,
        speechSpeed: speechSpeed,
      ),
    );
  }

  /// High-priority AI Tutor playback from base64 WAV returned by `/api/voice/ask`.
  /// Always preempts lower-priority lesson narration.
  Future<AudioPlaybackResult> playTutorAudioBytes({
    required String sourceKey,
    required String audioBase64,
    String provider = 'unknown',
    double speechSpeed = 1.0,
  }) {
    return _play(
      sourceKey: sourceKey,
      priority: AudioPriority.tutor,
      mode: 'tutor',
      run: () => _audioService.playAudioBytes(
        audioBase64: audioBase64,
        provider: provider,
        speechSpeed: speechSpeed,
      ),
    );
  }

  Future<AudioPlaybackResult> _play({
    required String sourceKey,
    required AudioPriority priority,
    required String mode,
    required Future<AudioPlaybackResult> Function() run,
  }) async {
    final token = ++_requestToken;
    _isRequesting = true;
    _lastError = null;
    notifyListeners();

    // Stop any previous Drishti audio before starting the new track.
    await _audioService.stop();
    if (token != _requestToken) {
      return const AudioPlaybackResult(
        audioAvailable: false,
        playbackStarted: false,
        note: 'Cancelled by newer audio request.',
      );
    }

    _activeSourceKey = sourceKey;
    _activePriority = priority;
    _activeMode = mode;

    AudioPlaybackResult result;
    try {
      result = await run();
    } catch (error) {
      if (token != _requestToken) {
        return const AudioPlaybackResult(
          audioAvailable: false,
          playbackStarted: false,
          note: 'Cancelled by newer audio request.',
        );
      }
      debugPrint('LearningAudioController error: ${error.runtimeType}');
      _isRequesting = false;
      _isPlaying = false;
      _lastError = error.toString();
      if (priority == AudioPriority.tutor) {
        _activePriority = AudioPriority.other;
      }
      notifyListeners();
      return AudioPlaybackResult(
        audioAvailable: false,
        playbackStarted: false,
        errorMessage: 'Unable to play audio: ${error.runtimeType}',
      );
    }
    if (token != _requestToken) {
      // A newer navigation/request superseded this one while synthesizing.
      await _audioService.stop();
      return const AudioPlaybackResult(
        audioAvailable: false,
        playbackStarted: false,
        note: 'Cancelled by newer audio request.',
      );
    }

    _isRequesting = false;
    _isPlaying = result.playbackStarted;
    _lastError = result.errorMessage;
    if (!_isPlaying && priority == AudioPriority.tutor) {
      _activePriority = AudioPriority.other;
    }
    notifyListeners();
    return result;
  }

  Future<void> pause() async {
    await _audioService.pause();
    _isPlaying = false;
    notifyListeners();
  }

  Future<void> replay() async {
    await _audioService.replay();
    _isPlaying = _audioService.isPlaying;
    notifyListeners();
  }

  Future<void> stop({String? onlyIfMode}) async {
    if (onlyIfMode != null && _activeMode != onlyIfMode) return;
    _requestToken++;
    _isRequesting = false;
    await _audioService.stop();
    _isPlaying = false;
    _activePriority = AudioPriority.other;
    notifyListeners();
  }

  /// Clears played-once history when explicitly leaving a lesson.
  void resetLessonHistory() {
    _playedKeys.clear();
  }

  @override
  void dispose() {
    _audioService.onPlaybackStateChanged = null;
    super.dispose();
  }
}
