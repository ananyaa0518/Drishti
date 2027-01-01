import 'dart:async';
import 'dart:convert';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart' as ja;

import '../data/repositories/api_repositories.dart';

class AudioPlaybackResult {
  const AudioPlaybackResult({
    required this.audioAvailable,
    required this.playbackStarted,
    this.provider = 'unknown',
    this.note,
    this.errorMessage,
  });

  final bool audioAvailable;
  final bool playbackStarted;
  final String provider;
  final String? note;
  final String? errorMessage;
}

abstract class AudioBytePlayer {
  Stream<bool> get playingStream;
  Future<void> playWavBytes(Uint8List bytes, {double speed = 1.0});
  Future<void> pause();
  Future<void> stop();
  Future<void> dispose();
}

/// Production player backed by `just_audio` and managed by a single explicit
/// `audio_session` owner.
///
/// Key fixes for Android TalkBack / speech coexistence:
/// 1. `handleInterruptions: false` and `handleAudioSessionActivation: false`
///    prevent `just_audio` and our `AudioSession` listener from double-handling
///    focus events.
/// 2. Explicit `session.setActive(true)` requests Android audio focus before
///    playback starts, and `setActive(false)` releases it on pause/stop/complete.
/// 3. Transient `duck` events lower volume briefly instead of calling `pause()`,
///    so TalkBack/system dings never permanently silence Drishti narration.
/// 4. Transient `pause` events pause only when active and auto-resume when the
///    interruption ends (never after a manual pause/stop).
/// 5. `_player.play()` is NOT awaited until completion — `just_audio`'s
///    `play()` Future completes when playback ends/pauses/stops, not when it
///    starts. Starting playback unawaited and tracking `playerStateStream`
///    ensures `isPlaying` and `NarrationManagedContent` are accurate for the
///    ENTIRE playback duration.
///
/// Note: Android does NOT allow third-party apps to globally mute or block
/// TalkBack (`USAGE_ASSISTANCE_ACCESSIBILITY`). These settings coordinate
/// media/speech focus cleanly without attempting to disable TalkBack.
class JustAudioBytePlayer implements AudioBytePlayer {
  JustAudioBytePlayer()
      : _player = ja.AudioPlayer(
          handleInterruptions: false,
          handleAudioSessionActivation: false,
        ) {
    _configureAudioSession();
    _stateSub = _player.playerStateStream.listen((state) {
      debugPrint(
        'JustAudio state: playing=${state.playing} '
        'processing=${state.processingState}',
      );
      final active =
          state.playing && state.processingState != ja.ProcessingState.completed;
      if (!_playingController.isClosed) {
        _playingController.add(active);
      }
      if (state.processingState == ja.ProcessingState.completed) {
        _pausedByInterruption = false;
        _manualStopOrPause = false;
        // Reset position/state so replay works cleanly and release focus.
        unawaited(_player.pause());
        unawaited(_setSessionActive(false));
      }
    });
    _eventSub = _player.playbackEventStream.listen(
      (_) {},
      onError: (Object error, StackTrace _) {
        debugPrint('JustAudio playbackEvent error: ${error.runtimeType}');
        if (!_playingController.isClosed) {
          _playingController.add(false);
        }
      },
    );
  }

  final ja.AudioPlayer _player;
  final StreamController<bool> _playingController =
      StreamController<bool>.broadcast();
  AudioSession? _session;
  StreamSubscription<ja.PlayerState>? _stateSub;
  StreamSubscription<ja.PlaybackEvent>? _eventSub;
  StreamSubscription<AudioInterruptionEvent>? _interruptionSub;
  Future<void>? _configureFuture;
  bool _pausedByInterruption = false;
  bool _manualStopOrPause = false;

  @override
  Stream<bool> get playingStream => _playingController.stream;

  Future<void> _configureAudioSession() {
    return _configureFuture ??= _doConfigureAudioSession();
  }

  Future<void> _doConfigureAudioSession() async {
    try {
      final session = await AudioSession.instance;
      _session = session;
      await session.configure(
        const AudioSessionConfiguration(
          avAudioSessionCategory: AVAudioSessionCategory.playback,
          avAudioSessionMode: AVAudioSessionMode.spokenAudio,
          androidAudioAttributes: AndroidAudioAttributes(
            contentType: AndroidAudioContentType.speech,
            usage: AndroidAudioUsage.media,
          ),
          androidAudioFocusGainType: AndroidAudioFocusGainType.gainTransient,
        ),
      );
      _interruptionSub = session.interruptionEventStream.listen(
        _handleInterruption,
      );
      debugPrint('AudioSession configured: speech/media/gainTransient');
    } catch (error) {
      debugPrint('AudioSession configure error: ${error.runtimeType}');
    }
  }

  void _handleInterruption(AudioInterruptionEvent event) {
    debugPrint(
      'AudioSession interruption: begin=${event.begin} type=${event.type}',
    );
    if (event.begin) {
      switch (event.type) {
        case AudioInterruptionType.duck:
          // Duck temporarily instead of pausing so brief events never kill
          // Drishti's narration.
          unawaited(_player.setVolume(0.45));
        case AudioInterruptionType.pause:
          if (_player.playing && !_manualStopOrPause) {
            _pausedByInterruption = true;
            unawaited(_player.pause());
          }
        case AudioInterruptionType.unknown:
          // Permanent focus loss (e.g., phone call / another media app).
          _pausedByInterruption = false;
          unawaited(_player.pause());
      }
    } else {
      switch (event.type) {
        case AudioInterruptionType.duck:
          unawaited(_player.setVolume(1.0));
        case AudioInterruptionType.pause:
          if (_pausedByInterruption && !_manualStopOrPause) {
            _pausedByInterruption = false;
            unawaited(_resumeAfterInterruption());
          }
        case AudioInterruptionType.unknown:
          break;
      }
    }
  }

  Future<void> _resumeAfterInterruption() async {
    await _setSessionActive(true);
    unawaited(_player.setVolume(1.0));
    unawaited(
      _player.play().catchError((Object error) {
        debugPrint('JustAudio resume error: ${error.runtimeType}');
      }),
    );
  }

  Future<bool> _setSessionActive(bool active) async {
    final session = _session;
    if (session == null) return false;
    try {
      final granted = await session.setActive(active);
      debugPrint('AudioSession setActive($active) -> $granted');
      return granted;
    } catch (error) {
      debugPrint('AudioSession setActive($active) error: ${error.runtimeType}');
      return false;
    }
  }

  @override
  Future<void> playWavBytes(
    Uint8List bytes, {
    double speed = 1.0,
  }) async {
    await _configureAudioSession();
    _manualStopOrPause = false;
    _pausedByInterruption = false;

    final granted = await _setSessionActive(true);
    if (!granted) {
      debugPrint(
        'AudioSession warning: focus not granted; attempting playback anyway.',
      );
    }

    final encoded = base64Encode(bytes);
    await _player.setUrl('data:audio/wav;base64,$encoded');
    await _player.setVolume(1.0);
    await _player.setSpeed(speed.clamp(0.5, 2.0));

    // Do NOT await _player.play() — in just_audio it completes when playback
    // finishes/pauses/stops, not when playback starts. playerStateStream tracks
    // actual playing & completion state.
    unawaited(
      _player.play().catchError((Object error) {
        debugPrint('JustAudio play error: ${error.runtimeType}');
        if (!_playingController.isClosed) {
          _playingController.add(false);
        }
      }),
    );
  }

  @override
  Future<void> pause() async {
    _manualStopOrPause = true;
    _pausedByInterruption = false;
    await _player.pause();
    await _setSessionActive(false);
  }

  @override
  Future<void> stop() async {
    _manualStopOrPause = true;
    _pausedByInterruption = false;
    await _player.stop();
    await _setSessionActive(false);
  }

  @override
  Future<void> dispose() async {
    await _stateSub?.cancel();
    await _eventSub?.cancel();
    await _interruptionSub?.cancel();
    await _setSessionActive(false);
    await _playingController.close();
    await _player.dispose();
  }
}

class AudioService {
  AudioService(
    this._voiceRepo, {
    AudioBytePlayer? player,
  }) : _player = player ?? JustAudioBytePlayer() {
    _playingSub = _player.playingStream.listen((playing) {
      if (_isPlaying != playing) {
        _isPlaying = playing;
        onPlaybackStateChanged?.call(playing);
      }
    });
  }

  final ApiVoiceRepository _voiceRepo;
  final AudioBytePlayer _player;
  StreamSubscription<bool>? _playingSub;

  /// Optional UI callback fired when playback starts, pauses, stops, or completes.
  ValueChanged<bool>? onPlaybackStateChanged;

  bool _isPlaying = false;
  Uint8List? _lastAudioBytes;
  double _lastSpeed = 1.0;

  bool get isPlaying => _isPlaying;
  bool get hasReplayableAudio => _lastAudioBytes != null;

  void _setPlaying(bool value) {
    if (_isPlaying != value) {
      _isPlaying = value;
      onPlaybackStateChanged?.call(value);
    }
  }

  /// Requests TTS from the backend and plays the returned audio.
  Future<AudioPlaybackResult> playSpokenText(
    String spokenText, {
    String language = 'en-IN',
    double speechSpeed = 1.0,
  }) async {
    _setPlaying(false);

    final result = await _voiceRepo.synthesize(
      spokenText: spokenText,
      language: language,
      speechSpeed: speechSpeed,
    );

    final provider = result['provider'] as String? ?? 'unknown';
    final available = result['audio_available'] as bool? ?? false;
    final b64 = result['audio_base64'] as String?;
    final note = result['note'] as String?;

    if (!available || b64 == null || b64.isEmpty) {
      return AudioPlaybackResult(
        audioAvailable: false,
        playbackStarted: false,
        provider: provider,
        note: note ?? 'Audio is not available from provider ($provider).',
      );
    }

    return playAudioBytes(
      audioBase64: b64,
      provider: provider,
      speechSpeed: speechSpeed,
    );
  }

  /// Plays Base64 WAV audio received directly from `/api/voice/ask` or TTS.
  Future<AudioPlaybackResult> playAudioBytes({
    required String audioBase64,
    String provider = 'unknown',
    double speechSpeed = 1.0,
  }) async {
    _setPlaying(false);

    Uint8List bytes;
    try {
      bytes = base64Decode(audioBase64);
    } catch (error) {
      debugPrint('AudioService base64 decode error: ${error.runtimeType}');
      return AudioPlaybackResult(
        audioAvailable: false,
        playbackStarted: false,
        provider: provider,
        errorMessage: 'Failed to decode audio returned by the backend.',
      );
    }

    if (bytes.isEmpty) {
      return AudioPlaybackResult(
        audioAvailable: false,
        playbackStarted: false,
        provider: provider,
        note: 'The returned audio is empty.',
      );
    }

    try {
      _lastAudioBytes = bytes;
      _lastSpeed = speechSpeed;
      await _player.playWavBytes(bytes, speed: speechSpeed);
      _setPlaying(true);
      return AudioPlaybackResult(
        audioAvailable: true,
        playbackStarted: true,
        provider: provider,
      );
    } catch (error) {
      debugPrint('AudioService playback error: ${error.runtimeType}');
      _setPlaying(false);
      return AudioPlaybackResult(
        audioAvailable: true,
        playbackStarted: false,
        provider: provider,
        errorMessage:
            'Unable to play generated audio (${error.runtimeType}).',
      );
    }
  }

  Future<void> pause() async {
    await _player.pause();
    _setPlaying(false);
  }

  Future<void> replay() async {
    final bytes = _lastAudioBytes;
    if (bytes == null) return;
    await _player.playWavBytes(bytes, speed: _lastSpeed);
    _setPlaying(true);
  }

  Future<void> stop() async {
    await _player.stop();
    _setPlaying(false);
  }

  Future<void> dispose() async {
    _setPlaying(false);
    await _playingSub?.cancel();
    await _player.dispose();
  }
}
