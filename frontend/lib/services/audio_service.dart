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

/// Production player backed by `just_audio` and configured via `audio_session`
/// for speech playback alongside Android accessibility services.
class JustAudioBytePlayer implements AudioBytePlayer {
  JustAudioBytePlayer() : _player = ja.AudioPlayer() {
    _configureAudioSession();
    _stateSub = _player.playerStateStream.listen((state) {
      final active =
          state.playing && state.processingState != ja.ProcessingState.completed;
      if (!_playingController.isClosed) {
        _playingController.add(active);
      }
      if (state.processingState == ja.ProcessingState.completed) {
        // Reset position/state so replay works cleanly.
        _player.pause();
      }
    });
  }

  final ja.AudioPlayer _player;
  final StreamController<bool> _playingController =
      StreamController<bool>.broadcast();
  StreamSubscription<ja.PlayerState>? _stateSub;
  StreamSubscription<AudioInterruptionEvent>? _interruptionSub;
  bool _sessionConfigured = false;

  @override
  Stream<bool> get playingStream => _playingController.stream;

  Future<void> _configureAudioSession() async {
    if (_sessionConfigured) return;
    _sessionConfigured = true;
    try {
      final session = await AudioSession.instance;
      await session.configure(
        const AudioSessionConfiguration(
          avAudioSessionCategory: AVAudioSessionCategory.playback,
          avAudioSessionMode: AVAudioSessionMode.spokenAudio,
          androidAudioAttributes: AndroidAudioAttributes(
            contentType: AndroidAudioContentType.speech,
            usage: AndroidAudioUsage.media,
          ),
          androidAudioFocusGainType:
              AndroidAudioFocusGainType.gainTransientMayDuck,
        ),
      );
      _interruptionSub = session.interruptionEventStream.listen((event) {
        if (event.begin) {
          _player.pause();
        }
      });
    } catch (error) {
      debugPrint('AudioSession configure error: ${error.runtimeType}');
    }
  }

  @override
  Future<void> playWavBytes(
    Uint8List bytes, {
    double speed = 1.0,
  }) async {
    await _configureAudioSession();
    final encoded = base64Encode(bytes);
    await _player.setUrl('data:audio/wav;base64,$encoded');
    await _player.setSpeed(speed.clamp(0.5, 2.0));
    await _player.play();
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<void> dispose() async {
    await _stateSub?.cancel();
    await _interruptionSub?.cancel();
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
