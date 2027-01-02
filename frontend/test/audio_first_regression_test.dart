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

class _TestAudioPlayer implements AudioBytePlayer {
  final StreamController<bool> _ctrl = StreamController<bool>.broadcast();
  int playCalls = 0;
  int stopCalls = 0;

  @override
  Stream<bool> get playingStream => _ctrl.stream;

  @override
  Future<void> playWavBytes(Uint8List bytes, {double speed = 1.0}) async {
    playCalls++;
    _ctrl.add(true);
  }

  void complete() => _ctrl.add(false);

  @override
  Future<void> pause() async {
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

MockClient _createRegressionBackend({
  List<String>? synthesizedTexts,
  bool failTts = false,
}) {
  final wavB64 = base64Encode(Uint8List.fromList([82, 73, 70, 70, 1, 2]));
  return MockClient((req) async {
    final path = req.url.path;

    if (path == '/api/voice/synthesize') {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      synthesizedTexts?.add(body['spoken_text'] as String? ?? '');
      if (failTts) {
        return _json({'detail': 'TTS unavailable'}, 503);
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

    if (path == '/api/subjects') {
      return _json({
        'status': 'success',
        'subjects': [
          {
            'id': 'sub-science',
            'name': 'Science',
            'description': 'Explore nature.',
            'spoken_text': 'Science subject.',
            'accessible_text': 'Science subject.',
            'icon_key': 'science',
            'lesson_count': 1,
            'display_order': 1,
          },
          {
            'id': 'sub-math',
            'name': 'Mathematics',
            'description': 'Learn numbers.',
            'spoken_text': 'Math subject.',
            'accessible_text': 'Math subject.',
            'icon_key': 'math',
            'lesson_count': 1,
            'display_order': 2,
          },
        ],
      });
    }

    if ((path.startsWith('/api/lessons/') && !path.endsWith('/quiz')) ||
        (path.startsWith('/api/subjects/') && path.endsWith('/lessons'))) {
      return _json({
        'status': 'success',
        'lessons': [
          {
            'id': 'les-water-cycle',
            'subject_id': 'sub-science',
            'title': 'Water Cycle',
            'description': 'Rain journey.',
            'class_level': 'Class 3',
            'estimated_minutes': 12,
            'display_order': 1,
            'supported_languages': ['en-IN', 'hi-IN'],
            'spoken_text': 'Welcome to the Water Cycle lesson.',
            'accessible_text': 'Accessible water cycle.',
            'learning_objectives': ['Explain evaporation'],
            'available_modes': ['listen', 'explore', 'read_touch'],
          },
        ],
      });
    }

    if (path == '/api/lesson/les-water-cycle') {
      return _json({
        'status': 'success',
        'lesson': {
          'id': 'les-water-cycle',
          'subject_id': 'sub-science',
          'title': 'Water Cycle',
          'description': 'Rain journey.',
          'class_level': 'Class 3',
          'estimated_minutes': 12,
          'display_order': 1,
          'supported_languages': ['en-IN', 'hi-IN'],
          'spoken_text': 'Welcome to the Water Cycle lesson.',
          'accessible_text': 'Accessible water cycle.',
          'learning_objectives': ['Explain evaporation'],
          'available_modes': ['listen', 'explore', 'read_touch'],
          'has_simulation': true,
          'sections': [
            {
              'id': 'wc-sec-1',
              'order': 1,
              'title': 'Heating and Evaporation',
              'spoken_text': 'The Sun warms liquid water.',
              'accessible_text': 'Sunlight warms liquid water into vapor.',
              'braille_text': '1. Evaporation: Sun warms water.',
              'tactile_activity': 'Optional: Feel a warm cup.',
            },
          ],
        },
      });
    }

    if (path == '/api/sessions' && req.method == 'POST') {
      return _json({
        'status': 'success',
        'session': {'id': 'sess-reg', 'lesson_id': 'les-water-cycle'},
      }, 201);
    }

    if (path == '/api/sessions/sess-reg/simulations/les-water-cycle') {
      return _json({
        'status': 'success',
        'simulation': {
          'session_id': 'sess-reg',
          'lesson_id': 'les-water-cycle',
          'total_stages': 2,
          'selected_prediction_id': null,
          'action_executed': false,
          'completed': false,
          'current_stage': {
            'id': 'heating',
            'order': 1,
            'title': 'Stage 1: Heating',
            'prompt': 'What happens when sunlight warms water?',
            'action_label': 'Warm the Water',
            'has_next_stage': true,
            'predictions': [
              {'id': 'warm_up', 'label': 'It evaporates'},
            ],
          },
        },
      });
    }

    if (path == '/api/lessons/les-water-cycle/quiz') {
      return _json({
        'status': 'success',
        'quiz': {
          'lesson_id': 'les-water-cycle',
          'questions': [
            {
              'id': 'q1',
              'lesson_id': 'les-water-cycle',
              'spoken_text': 'What happens when the Sun heats water?',
              'accessible_text': 'What happens when the Sun heats water?',
              'options': ['Evaporation', 'Freezing'],
              'correct_answer': 'Evaporation',
              'hint_spoken': 'Think about water turning into vapor.',
              'hint_accessible': 'Think about water turning into vapor.',
            },
          ],
        },
      });
    }

    if (path == '/api/sessions/sess-reg/quizzes/les-water-cycle/attempts' &&
        req.method == 'POST') {
      return _json({
        'status': 'success',
        'attempt': {
          'id': 'att-1',
          'current_index': 0,
          'question_states': {'q1': 'unanswered'},
        },
      }, 201);
    }

    if (path == '/api/quiz-attempts/att-1/answers' && req.method == 'POST') {
      return _json({
        'status': 'success',
        'feedback': {
          'is_correct': true,
          'can_retry': false,
          'spoken_text': 'Great job! Water turns into vapor.',
          'accessible_text': 'Correct! Water turns into vapor.',
          'attempt': {
            'id': 'att-1',
            'current_index': 0,
            'question_states': {'q1': 'correct'},
          },
        },
      });
    }

    if (path == '/api/tutor/suggestions/les-water-cycle') {
      return _json({
        'status': 'success',
        'suggestions': ['Why does it rain?'],
      });
    }

    if (path == '/api/sessions/sess-reg/tutor/messages' &&
        req.method == 'POST') {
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

    if (path == '/api/progress' || path.startsWith('/api/progress/')) {
      return _json({
        'status': 'success',
        'progress': {'lessons': []},
      });
    }

    if (path.startsWith('/api/quiz-results/')) {
      return _json({'status': 'success', 'results': []});
    }

    return _json({'detail': 'Not found'}, 404);
  });
}

void main() {
  group('Phase 4 — Audio Lifecycle Regression', () {
    testWidgets(
      'WelcomeScreen auto-narrates via LearningAudioController and stops on dispose',
      (tester) async {
        final player = _TestAudioPlayer();
        final controller = DrishtiController.createApi(
          baseUrl: 'http://127.0.0.1:8000',
          httpClient: _createRegressionBackend(),
          audioPlayer: player,
          recorderService: _NoopRecorder(),
        );

        await tester.pumpWidget(
          DrishtiApp(controller: controller, initialLocation: '/'),
        );
        await tester.pumpAndSettle();

        expect(player.playCalls, 1);
        expect(controller.audioController.activeMode, 'welcome');
        expect(controller.audioController.activeSourceKey, 'welcome:intro');

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        expect(controller.audioController.isPlaying, isFalse);
      },
    );

    testWidgets(
      'SetupConfirmationScreen auto-narrates via LearningAudioController and stops on dispose',
      (tester) async {
        final player = _TestAudioPlayer();
        final controller = DrishtiController.createApi(
          baseUrl: 'http://127.0.0.1:8000',
          httpClient: _createRegressionBackend(),
          audioPlayer: player,
          recorderService: _NoopRecorder(),
        );

        await tester.pumpWidget(
          DrishtiApp(
            controller: controller,
            initialLocation: '/setup-confirmation',
          ),
        );
        await tester.pumpAndSettle();

        expect(player.playCalls, 1);
        expect(controller.audioController.activeMode, 'setup_confirm');
        expect(
          controller.audioController.activeSourceKey,
          'onboarding:confirm',
        );

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        expect(controller.audioController.isPlaying, isFalse);
      },
    );

    testWidgets(
      'LessonIntroScreen auto-narrates via LearningAudioController and stops on dispose',
      (tester) async {
        final player = _TestAudioPlayer();
        final controller = DrishtiController.createApi(
          baseUrl: 'http://127.0.0.1:8000',
          httpClient: _createRegressionBackend(),
          audioPlayer: player,
          recorderService: _NoopRecorder(),
        );

        await tester.pumpWidget(
          DrishtiApp(
            controller: controller,
            initialLocation: '/lessons/les-water-cycle/intro',
          ),
        );
        await tester.pumpAndSettle();

        expect(player.playCalls, 1);
        expect(controller.audioController.activeMode, 'intro');
        expect(
          controller.audioController.activeSourceKey,
          'intro:les-water-cycle',
        );

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        expect(controller.audioController.isPlaying, isFalse);
      },
    );
  });

  group('Phase 4 — Learning & Quiz Regression', () {
    testWidgets(
      'ListenModeScreen updates playback controls when audio completes',
      (tester) async {
        final player = _TestAudioPlayer();
        final controller = DrishtiController.createApi(
          baseUrl: 'http://127.0.0.1:8000',
          httpClient: _createRegressionBackend(),
          audioPlayer: player,
          recorderService: _NoopRecorder(),
        );

        await tester.pumpWidget(
          DrishtiApp(
            controller: controller,
            initialLocation: '/lessons/les-water-cycle/listen',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Pause'), findsOneWidget);
        expect(find.text('Stop'), findsOneWidget);
        expect(find.text('Play Audio'), findsNothing);
        expect(find.text('The Sun warms liquid water.'), findsNothing);

        player.complete();
        await tester.pumpAndSettle();

        expect(find.text('Replay'), findsOneWidget);
        expect(find.text('Done'), findsOneWidget);
      },
    );

    testWidgets(
      'ExploreModeScreen handles narration error gracefully without hiding content',
      (tester) async {
        final player = _TestAudioPlayer();
        final controller = DrishtiController.createApi(
          baseUrl: 'http://127.0.0.1:8000',
          httpClient: _createRegressionBackend(failTts: true),
          audioPlayer: player,
          recorderService: _NoopRecorder(),
        );

        await tester.pumpWidget(
          DrishtiApp(
            controller: controller,
            initialLocation: '/lessons/les-water-cycle/explore',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Stage 1: Heating'), findsOneWidget);
        expect(
          find.text('What happens when sunlight warms water?'),
          findsOneWidget,
        );
        expect(find.textContaining('Unable to play audio'), findsOneWidget);
      },
    );

    test('ReadTouchModeScreen data layer preserves brailleText field', () async {
      final controller = DrishtiController.createApi(
        baseUrl: 'http://127.0.0.1:8000',
        httpClient: _createRegressionBackend(),
        audioPlayer: _TestAudioPlayer(),
        recorderService: _NoopRecorder(),
      );

      final content = await controller.curriculumRepository
          .getLessonContent('les-water-cycle');
      expect(content, isNotNull);
      expect(
        content!.sections.first.brailleText,
        '1. Evaporation: Sun warms water.',
      );
    });

    testWidgets(
      'QuizScreen auto-narrates question and answer feedback while options stay accessible',
      (tester) async {
        final handle = tester.ensureSemantics();
        final synthesized = <String>[];
        final player = _TestAudioPlayer();
        final controller = DrishtiController.createApi(
          baseUrl: 'http://127.0.0.1:8000',
          httpClient: _createRegressionBackend(synthesizedTexts: synthesized),
          audioPlayer: player,
          recorderService: _NoopRecorder(),
        );

        await tester.pumpWidget(
          DrishtiApp(
            controller: controller,
            initialLocation: '/lessons/les-water-cycle/quiz',
          ),
        );
        await tester.pumpAndSettle();

        expect(
          synthesized,
          contains(
            'Let us begin the quiz. What happens when the Sun heats water?',
          ),
        );
        expect(find.text('Replay Question'), findsOneWidget);
        expect(find.bySemanticsLabel('Evaporation'), findsOneWidget);
        expect(find.bySemanticsLabel('Freezing'), findsOneWidget);

        await tester.tap(find.text('Evaporation'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Submit Answer'));
        await tester.tap(find.text('Submit Answer'));
        await tester.pumpAndSettle();

        expect(
          synthesized,
          contains('Great job! Water turns into vapor.'),
        );
        expect(find.text('Correct! Water turns into vapor.'), findsOneWidget);

        handle.dispose();
      },
    );

    testWidgets(
      'QuizResultScreen auto-narrates concise final score summary',
      (tester) async {
        final synthesized = <String>[];
        final player = _TestAudioPlayer();
        final controller = DrishtiController.createApi(
          baseUrl: 'http://127.0.0.1:8000',
          httpClient: _createRegressionBackend(synthesizedTexts: synthesized),
          audioPlayer: player,
          recorderService: _NoopRecorder(),
        );

        await tester.pumpWidget(
          DrishtiApp(
            controller: controller,
            initialLocation:
                '/lessons/les-water-cycle/quiz/result?score=3&total=4&skipped=1',
          ),
        );
        await tester.pumpAndSettle();

        expect(
          synthesized,
          contains(
            'Quiz complete. You scored 3 out of 4, with 1 skipped.',
          ),
        );
        expect(find.text('Final Score: 3 / 4'), findsOneWidget);
        expect(find.text('Skipped Questions: 1'), findsOneWidget);
      },
    );
  });

  group('Phase 4 — UI & Accessibility Regression', () {
    testWidgets(
      'HomeScreen removes duplicate Settings and Browse All Subjects buttons',
      (tester) async {
        final controller = DrishtiController.createApi(
          baseUrl: 'http://127.0.0.1:8000',
          httpClient: _createRegressionBackend(),
          audioPlayer: _TestAudioPlayer(),
          recorderService: _NoopRecorder(),
        );

        await tester.pumpWidget(
          DrishtiApp(controller: controller, initialLocation: '/home'),
        );
        await tester.pumpAndSettle();

        expect(find.text('Browse All Subjects'), findsNothing);
        expect(find.byIcon(Icons.settings), findsOneWidget);
        expect(find.byIcon(Icons.accessibility_new), findsNothing);
      },
    );

    testWidgets(
      'TutorScreen removes duplicate Close Tutor button and provider labels',
      (tester) async {
        final player = _TestAudioPlayer();
        final controller = DrishtiController.createApi(
          baseUrl: 'http://127.0.0.1:8000',
          httpClient: _createRegressionBackend(),
          audioPlayer: player,
          recorderService: _NoopRecorder(),
        );

        await tester.pumpWidget(
          DrishtiApp(controller: controller, initialLocation: '/tutor'),
        );
        await tester.pumpAndSettle();

        expect(find.text('Close Tutor'), findsNothing);
        expect(find.byTooltip('Close Tutor'), findsOneWidget);

        await tester.tap(find.text('Why does it rain?'));
        await tester.pumpAndSettle();

        expect(find.textContaining('Provider:'), findsNothing);
        expect(find.text('Heavy drops fall as rain.'), findsOneWidget);
        expect(player.playCalls, 1);
      },
    );

    testWidgets(
      'ProgressScreen uses MergeSemantics for summary rows',
      (tester) async {
        final controller = DrishtiController.createApi(
          baseUrl: 'http://127.0.0.1:8000',
          httpClient: _createRegressionBackend(),
          audioPlayer: _TestAudioPlayer(),
          recorderService: _NoopRecorder(),
        );

        await tester.pumpWidget(
          DrishtiApp(controller: controller, initialLocation: '/progress'),
        );
        await tester.pumpAndSettle();

        final lessonsStartedMerge = find.ancestor(
          of: find.text('Lessons Started'),
          matching: find.byType(MergeSemantics),
        );
        expect(lessonsStartedMerge, findsOneWidget);
      },
    );
  });
}
