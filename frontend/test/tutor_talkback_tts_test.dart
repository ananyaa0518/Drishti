import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:drishti/app/app.dart';
import 'package:drishti/data/repositories/drishti_scope.dart';
import 'package:drishti/services/audio_recorder_service.dart';
import 'package:drishti/services/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

class _ControllablePlayer implements AudioBytePlayer {
  _ControllablePlayer({this.shouldThrow = false});

  final bool shouldThrow;
  final StreamController<bool> _ctrl = StreamController<bool>.broadcast();
  int playCalls = 0;
  int stopCalls = 0;
  int pauseCalls = 0;

  @override
  Stream<bool> get playingStream => _ctrl.stream;

  @override
  Future<void> playWavBytes(Uint8List bytes, {double speed = 1.0}) async {
    playCalls++;
    if (shouldThrow) throw Exception('ExoPlayer failure');
    _ctrl.add(true);
  }

  void simulateComplete() => _ctrl.add(false);

  @override
  Future<void> pause() async {
    pauseCalls++;
    _ctrl.add(false);
  }

  @override
  Future<void> stop() async {
    stopCalls++;
    _ctrl.add(false);
  }

  @override
  Future<void> dispose() async {
    await _ctrl.close();
  }
}

class _NoopRecorder implements AudioRecorderService {
  @override
  bool get isRecording => false;
  @override
  Future<bool> requestPermission() async => false;
  @override
  Future<void> startRecording() async {}
  @override
  Future<RecordedAudio> stopRecording() async =>
      RecordedAudio(bytes: Uint8List(0));
  @override
  Future<void> cancel() async {}
}

http.Response _json(Map<String, dynamic> body, [int status = 200]) {
  return http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json'},
  );
}

MockClient _tutorBackend() {
  final wavB64 = base64Encode(Uint8List.fromList([82, 73, 70, 70, 1, 2]));
  return MockClient((req) async {
    final path = req.url.path;
    if (path == '/api/tutor/suggestions/les-water-cycle') {
      return _json({
        'status': 'success',
        'suggestions': ['Why does it rain?'],
      });
    }
    if (path == '/api/sessions') {
      return _json({
        'status': 'success',
        'session': {'id': 's1', 'lesson_id': 'les-water-cycle'},
      }, 201);
    }
    if (path == '/api/sessions/s1/tutor/messages') {
      return _json({
        'status': 'success',
        'reply': {
          'id': 'm1',
          'sender': 'tutor',
          'spoken_text': 'Heavy drops fall as rain.',
          'accessible_text': 'Heavy drops fall as rain.',
          'language': 'en-IN',
          'matched': true,
          'provider': 'mistral',
        },
      }, 201);
    }
    if (path == '/api/voice/synthesize') {
      return _json({
        'status': 'success',
        'result': {
          'audio_available': true,
          'audio_base64': wavB64,
          'provider': 'sarvam',
        },
      });
    }
    return _json({'detail': 'Not found'}, 404);
  });
}

void main() {
  group('TalkBack & TTS Coordination Fixes', () {
    testWidgets(
      'does NOT auto-play TTS when accessibleNavigation is true; explicit Play works and suppresses liveRegions while playing',
      (tester) async {
        final handle = tester.ensureSemantics();
        final player = _ControllablePlayer();
        final controller = DrishtiController.createApi(
          baseUrl: 'http://127.0.0.1:8000',
          httpClient: _tutorBackend(),
          audioPlayer: player,
          recorderService: _NoopRecorder(),
        );

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(accessibleNavigation: true),
            child: DrishtiApp(controller: controller, initialLocation: '/tutor'),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Why does it rain?'));
        await tester.pumpAndSettle();

        // No automatic TTS playback while TalkBack is active!
        expect(player.playCalls, 0);
        expect(find.text('Heavy drops fall as rain.'), findsOneWidget);
        expect(find.text('Tap Play Audio to hear this reply.'), findsOneWidget);

        // Explicit Play Audio starts playback and pauses redundant liveRegions
        final playBtn = find.text('Play Audio');
        await tester.ensureVisible(playBtn);
        await tester.tap(playBtn);
        await tester.pumpAndSettle();
        expect(player.playCalls, 1);
        expect(find.text('Pause Audio'), findsOneWidget);

        final replyNodeDuring = tester.getSemantics(
          find.text('Heavy drops fall as rain.'),
        );
        expect(
          replyNodeDuring.flagsCollection.isLiveRegion,
          isFalse,
        );

        // Playback completes -> normal TalkBack liveRegion resumes!
        player.simulateComplete();
        await tester.pumpAndSettle();
        expect(find.text('Audio finished.'), findsOneWidget);
        final replyNodeAfter = tester.getSemantics(
          find.text('Heavy drops fall as rain.'),
        );
        expect(
          replyNodeAfter.flagsCollection.isLiveRegion,
          isTrue,
        );

        handle.dispose();
      },
    );

    testWidgets(
      'auto-plays TTS when accessibleNavigation is false',
      (tester) async {
        final player = _ControllablePlayer();
        final controller = DrishtiController.createApi(
          baseUrl: 'http://127.0.0.1:8000',
          httpClient: _tutorBackend(),
          audioPlayer: player,
          recorderService: _NoopRecorder(),
        );

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(accessibleNavigation: false),
            child: DrishtiApp(controller: controller, initialLocation: '/tutor'),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Why does it rain?'));
        await tester.pumpAndSettle();

        expect(player.playCalls, 1);
        expect(find.text('Playing generated audio (sarvam)'), findsOneWidget);
      },
    );

    testWidgets(
      'surfaces playback error type without swallowing failure',
      (tester) async {
        final player = _ControllablePlayer(shouldThrow: true);
        final controller = DrishtiController.createApi(
          baseUrl: 'http://127.0.0.1:8000',
          httpClient: _tutorBackend(),
          audioPlayer: player,
          recorderService: _NoopRecorder(),
        );

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(accessibleNavigation: false),
            child: DrishtiApp(controller: controller, initialLocation: '/tutor'),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Why does it rain?'));
        await tester.pumpAndSettle();

        expect(
          find.textContaining('Unable to play generated audio'),
          findsOneWidget,
        );
        expect(controller.audioService.isPlaying, isFalse);
      },
    );
  });
}
