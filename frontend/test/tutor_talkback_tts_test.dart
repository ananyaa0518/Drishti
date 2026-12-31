import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:drishti/app/app.dart';
import 'package:drishti/core/network/drishti_api_client.dart';
import 'package:drishti/data/repositories/api_repositories.dart';
import 'package:drishti/data/repositories/drishti_scope.dart';
import 'package:drishti/services/audio_recorder_service.dart';
import 'package:drishti/services/audio_service.dart';
import 'package:drishti/services/learning_audio_controller.dart';
import 'package:drishti/shared/widgets/narration_managed_content.dart';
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

bool _isExcludedByNarration(WidgetTester tester, String text) {
  final textFinder = find.text(text);
  final excludeFinder = find.ancestor(
    of: textFinder,
    matching: find.byType(ExcludeSemantics),
  );
  if (excludeFinder.evaluate().isEmpty) return false;
  return tester.widget<ExcludeSemantics>(excludeFinder.first).excluding;
}

void main() {
  group('LearningAudioController', () {
    test(
      'deduplicates lesson narration unless force is true',
      () async {
        final player = _ControllablePlayer();
        final api = DrishtiApiClient(
          baseUrl: 'http://127.0.0.1:8000',
          httpClient: _tutorBackend(),
        );
        final service = AudioService(ApiVoiceRepository(api), player: player);
        final ctrl = LearningAudioController(service);

        final first = await ctrl.playLessonNarration(
          sourceKey: 'listen:les-1:sec-1',
          spokenText: 'Welcome to the water cycle.',
          mode: 'listen',
        );
        expect(first?.playbackStarted, isTrue);
        expect(player.playCalls, 1);

        final dup = await ctrl.playLessonNarration(
          sourceKey: 'listen:les-1:sec-1',
          spokenText: 'Welcome to the water cycle.',
          mode: 'listen',
        );
        expect(dup, isNull);
        expect(player.playCalls, 1);

        final forced = await ctrl.playLessonNarration(
          sourceKey: 'listen:les-1:sec-1',
          spokenText: 'Welcome to the water cycle.',
          mode: 'listen',
          force: true,
        );
        expect(forced?.playbackStarted, isTrue);
        expect(player.playCalls, 2);

        ctrl.dispose();
        await service.dispose();
      },
    );

    test(
      'tutor priority preempts lesson and lesson cannot preempt active tutor',
      () async {
        final player = _ControllablePlayer();
        final api = DrishtiApiClient(
          baseUrl: 'http://127.0.0.1:8000',
          httpClient: _tutorBackend(),
        );
        final service = AudioService(ApiVoiceRepository(api), player: player);
        final ctrl = LearningAudioController(service);

        await ctrl.playLessonNarration(
          sourceKey: 'listen:les-1:sec-1',
          spokenText: 'Water evaporates when heated.',
          mode: 'listen',
        );
        expect(ctrl.activePriority, AudioPriority.lesson);
        expect(ctrl.isPlaying, isTrue);

        await ctrl.playTutorText(
          sourceKey: 'tutor:m1',
          spokenText: 'Heavy drops fall as rain.',
        );
        expect(ctrl.activePriority, AudioPriority.tutor);
        expect(ctrl.activeMode, 'tutor');
        expect(player.stopCalls, greaterThanOrEqualTo(1));

        final blocked = await ctrl.playLessonNarration(
          sourceKey: 'listen:les-1:sec-2',
          spokenText: 'Clouds form high in the sky.',
          mode: 'listen',
        );
        expect(blocked, isNull);
        expect(ctrl.activeMode, 'tutor');

        // stop(onlyIfMode: 'listen') must NOT stop active tutor audio
        await ctrl.stop(onlyIfMode: 'listen');
        expect(ctrl.isPlaying, isTrue);
        expect(ctrl.activeMode, 'tutor');

        // stop(onlyIfMode: 'tutor') stops active tutor audio
        await ctrl.stop(onlyIfMode: 'tutor');
        expect(ctrl.isPlaying, isFalse);

        ctrl.dispose();
        await service.dispose();
      },
    );

    test(
      'cancels stale synthesis request when a newer request arrives',
      () async {
        final wavB64 = base64Encode(Uint8List.fromList([82, 73, 70, 70, 1, 2]));
        final firstCompleter = Completer<http.Response>();
        var callIndex = 0;

        final mock = MockClient((req) async {
          if (req.url.path == '/api/voice/synthesize') {
            callIndex++;
            if (callIndex == 1) {
              return firstCompleter.future;
            }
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

        final player = _ControllablePlayer();
        final api = DrishtiApiClient(
          baseUrl: 'http://127.0.0.1:8000',
          httpClient: mock,
        );
        final service = AudioService(ApiVoiceRepository(api), player: player);
        final ctrl = LearningAudioController(service);

        final req1 = ctrl.playLessonNarration(
          sourceKey: 'listen:les-1:sec-1',
          spokenText: 'First section.',
          mode: 'listen',
        );
        // Allow req1 to pass stop() and start its /api/voice/synthesize call.
        await Future<void>.delayed(Duration.zero);
        final req2 = ctrl.playLessonNarration(
          sourceKey: 'listen:les-1:sec-2',
          spokenText: 'Second section.',
          mode: 'listen',
        );

        final res2 = await req2;
        expect(res2?.playbackStarted, isTrue);
        expect(ctrl.activeSourceKey, 'listen:les-1:sec-2');

        firstCompleter.complete(
          _json({
            'status': 'success',
            'result': {
              'audio_available': true,
              'audio_base64': wavB64,
              'provider': 'sarvam',
            },
          }),
        );
        final res1 = await req1;
        expect(res1?.playbackStarted, isFalse);
        expect(ctrl.activeSourceKey, 'listen:les-1:sec-2');

        ctrl.dispose();
        await service.dispose();
      },
    );
  });

  group('TalkBack & TTS Coordination (Drishti Primary Voice)', () {
    testWidgets(
      'auto-plays TTS even when accessibleNavigation is true and keeps reply non-liveRegion',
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

        // Drishti TTS is primary: auto-plays even when TalkBack is active
        expect(player.playCalls, 1);
        expect(find.text('Request Audio'), findsNothing);
        expect(find.text('Play Audio'), findsNothing);
        expect(find.text('Heavy drops fall as rain.'), findsOneWidget);
        expect(find.text('Pause Audio'), findsOneWidget);

        // While Drishti TTS is actively narrating, reply semantics are excluded
        // so TalkBack does not duplicate the narration. Controls stay exposed!
        expect(
          _isExcludedByNarration(tester, 'Heavy drops fall as rain.'),
          isTrue,
        );
        expect(find.bySemanticsLabel('Pause Audio'), findsOneWidget);
        expect(find.bySemanticsLabel('Stop Audio'), findsOneWidget);

        // Playback completes -> status resets cleanly and reply text is exposed
        // again for TalkBack and refreshable Braille displays.
        player.simulateComplete();
        await tester.pumpAndSettle();
        expect(find.text('Audio finished.'), findsOneWidget);
        expect(find.text('Replay Response'), findsOneWidget);
        expect(find.text('Play Audio'), findsNothing);
        expect(
          _isExcludedByNarration(tester, 'Heavy drops fall as rain.'),
          isFalse,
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
      'replays cached audio without re-calling /api/voice/synthesize',
      (tester) async {
        final wavB64 = base64Encode(Uint8List.fromList([82, 73, 70, 70, 1, 2]));
        var synthesizeCalls = 0;
        final mock = MockClient((req) async {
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
            synthesizeCalls++;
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

        final player = _ControllablePlayer();
        final controller = DrishtiController.createApi(
          baseUrl: 'http://127.0.0.1:8000',
          httpClient: mock,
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

        expect(synthesizeCalls, 1);
        expect(player.playCalls, 1);

        // Complete playback, then tap Replay Response -> uses cached audio
        player.simulateComplete();
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Replay Response'));
        await tester.tap(find.text('Replay Response'));
        await tester.pumpAndSettle();

        expect(synthesizeCalls, 1);
        expect(player.playCalls, 2);
      },
    );

    testWidgets(
      'NarrationManagedContent excludes text only while matching mode is playing',
      (tester) async {
        final handle = tester.ensureSemantics();
        final player = _ControllablePlayer();
        final api = DrishtiApiClient(
          baseUrl: 'http://127.0.0.1:8000',
          httpClient: _tutorBackend(),
        );
        final service = AudioService(ApiVoiceRepository(api), player: player);
        final ctrl = LearningAudioController(service);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Column(
                children: [
                  NarrationManagedContent(
                    controller: ctrl,
                    mode: 'listen',
                    child: const Text('Water evaporates when heated.'),
                  ),
                  const Text('Braille reference stays exposed.'),
                ],
              ),
            ),
          ),
        );

        // Idle: both educational text and Braille text are exposed
        expect(
          _isExcludedByNarration(tester, 'Water evaporates when heated.'),
          isFalse,
        );
        expect(
          find.bySemanticsLabel('Braille reference stays exposed.'),
          findsOneWidget,
        );

        // Playing listen narration: narrated text excluded, Braille stays exposed
        await ctrl.playLessonNarration(
          sourceKey: 'listen:les-1:sec-1',
          spokenText: 'Water evaporates when heated.',
          mode: 'listen',
        );
        await tester.pump();
        expect(
          _isExcludedByNarration(tester, 'Water evaporates when heated.'),
          isTrue,
        );
        expect(
          find.bySemanticsLabel('Braille reference stays exposed.'),
          findsOneWidget,
        );

        // Paused: narrated text exposed again
        await ctrl.pause();
        await tester.pump();
        expect(
          _isExcludedByNarration(tester, 'Water evaporates when heated.'),
          isFalse,
        );

        // Unmount before disposing controller & service.
        await tester.pumpWidget(const SizedBox.shrink());
        ctrl.dispose();
        handle.dispose();
        await tester.runAsync(() => service.dispose());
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
