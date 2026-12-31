import 'dart:convert';
import 'dart:typed_data';

import 'package:drishti/app/app.dart';
import 'package:drishti/core/network/drishti_api_client.dart';
import 'package:drishti/core/storage/local_storage_service.dart';
import 'package:drishti/data/models/child_profile.dart';
import 'package:drishti/data/repositories/drishti_scope.dart';
import 'package:drishti/services/audio_recorder_service.dart';
import 'package:drishti/services/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

class _NoopPlayer implements AudioBytePlayer {
  @override
  Stream<bool> get playingStream => const Stream.empty();
  @override
  Future<void> playWavBytes(Uint8List bytes, {double speed = 1.0}) async {}
  @override
  Future<void> pause() async {}
  @override
  Future<void> stop() async {}
  @override
  Future<void> dispose() async {}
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

MockClient _createFakeBackend() {
  return MockClient((req) async {
    final path = req.url.path;
    if (path == '/api/subjects') {
      return _json({
        'status': 'success',
        'subjects': [
          {
            'id': 'sub-science',
            'name': 'Science',
            'description': 'Discover the water cycle.',
            'spoken_text': 'Science spoken.',
            'accessible_text': 'Science accessible.',
            'icon_key': 'science',
            'lesson_count': 1,
            'display_order': 1,
          },
        ],
      });
    }
    if (path == '/api/lessons/sub-science') {
      return _json({
        'status': 'success',
        'language': 'en-IN',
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
            'spoken_text': 'Water Cycle spoken.',
            'accessible_text': 'Water Cycle accessible.',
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
          'spoken_text': 'Water Cycle spoken.',
          'accessible_text': 'Water Cycle accessible.',
          'learning_objectives': ['Explain evaporation'],
          'available_modes': ['listen', 'explore', 'read_touch'],
          'has_simulation': true,
          'sections': [
            {
              'id': 'wc-sec-1',
              'order': 1,
              'title': 'Heating & Evaporation',
              'spoken_text': 'Sun warms water.',
              'accessible_text': 'Evaporation.',
              'braille_text': '1. Evaporation.',
            },
          ],
        },
      });
    }
    if (path == '/api/sessions' && req.method == 'POST') {
      return _json({
        'status': 'success',
        'session': {'id': 'sess-1', 'lesson_id': 'les-water-cycle'},
      }, 201);
    }
    if (path == '/api/sessions/sess-1/checkpoints' && req.method == 'POST') {
      return _json({'status': 'success'});
    }
    if (path == '/api/sessions/sess-1/simulations/les-water-cycle' &&
        req.method == 'GET') {
      return _json({
        'status': 'success',
        'simulation': {
          'session_id': 'sess-1',
          'lesson_id': 'les-water-cycle',
          'total_stages': 5,
          'selected_prediction_id': null,
          'action_executed': false,
          'completed': false,
          'current_stage': {
            'id': 'heating',
            'order': 1,
            'title': 'Stage 1: Sunlight Warms the Water',
            'prompt': 'What happens next?',
            'action_label': 'Warm the Water',
            'has_next_stage': true,
            'predictions': [
              {'id': 'warm_up', 'label': 'The water will warm up'},
            ],
          },
        },
      });
    }
    if (path == '/api/sessions/sess-1/simulations/les-water-cycle/actions') {
      return _json({
        'status': 'success',
        'result': {
          'feedback_accessible': 'Good prediction!',
          'outcome_title': 'Water Receives Heat',
          'outcome_explanation': 'The puddle warms up.',
          'is_correct_prediction': true,
          'state': {
            'session_id': 'sess-1',
            'lesson_id': 'les-water-cycle',
            'total_stages': 5,
            'selected_prediction_id': 'warm_up',
            'action_executed': true,
            'completed': false,
            'current_stage': {
              'id': 'heating',
              'order': 1,
              'title': 'Stage 1: Sunlight Warms the Water',
              'prompt': 'What happens next?',
              'action_label': 'Warm the Water',
              'has_next_stage': true,
              'predictions': [
                {'id': 'warm_up', 'label': 'The water will warm up'},
              ],
            },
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
    if (path == '/api/sessions/sess-1/tutor/messages' &&
        req.method == 'POST') {
      return _json({
        'status': 'success',
        'reply': {
          'id': 'msg-1',
          'sender': 'tutor',
          'spoken_text': 'Heavy drops fall as rain.',
          'accessible_text': 'Heavy drops fall as rain.',
          'language': 'en-IN',
          'matched': true,
          'provider': 'mock',
        },
      }, 201);
    }
    if (path == '/api/voice/synthesize') {
      return _json({
        'status': 'success',
        'result': {
          'audio_available': false,
          'provider': 'mock',
          'spoken_text': 'Hello',
          'note': 'Sarvam TTS not configured in demo mode.',
        },
      });
    }
    if (path == '/api/lessons/les-water-cycle/quiz') {
      return _json({
        'status': 'success',
        'quiz': {
          'quiz_id': 'quiz-water-cycle',
          'lesson_id': 'les-water-cycle',
          'title': 'Water Cycle Quiz',
          'questions': [
            {
              'id': 'q-wc-1',
              'lesson_id': 'les-water-cycle',
              'spoken_text': 'What happens when the Sun heats water?',
              'accessible_text': 'What happens when the Sun heats water?',
              'options': ['Evaporates', 'Turns into rock'],
            },
          ],
        },
      });
    }
    if (path == '/api/sessions/sess-1/quizzes/les-water-cycle/attempts') {
      return _json({
        'status': 'success',
        'attempt': {
          'id': 'att-1',
          'current_index': 0,
          'total_questions': 1,
          'score': 0,
          'skipped_count': 0,
          'question_states': {'q-wc-1': 'unanswered'},
          'completed': false,
        },
      }, 201);
    }
    if (path == '/api/quiz-attempts/att-1/answers') {
      return _json({
        'status': 'success',
        'feedback': {
          'question_id': 'q-wc-1',
          'status': 'correct',
          'is_correct': true,
          'can_retry': false,
          'accessible_text': 'Great job! That is correct.',
          'attempt': {
            'id': 'att-1',
            'current_index': 0,
            'total_questions': 1,
            'score': 1,
            'skipped_count': 0,
            'question_states': {'q-wc-1': 'correct'},
            'completed': false,
          },
        },
      });
    }
    if (path == '/api/quiz-attempts/att-1/complete') {
      return _json({
        'status': 'success',
        'attempt': {
          'id': 'att-1',
          'score': 1,
          'total_questions': 1,
          'skipped_count': 0,
          'completed': true,
        },
      });
    }
    if (path == '/api/progress') {
      return _json({
        'status': 'success',
        'progress': {
          'lessons_started': 1,
          'lessons_completed': 1,
          'lessons': [
            {
              'lesson_id': 'les-water-cycle',
              'lesson_title': 'Water Cycle',
              'started': true,
              'completed': true,
              'completion_status': 'completed',
              'completed_modes': ['explore'],
              'quiz_completed': true,
              'progress_percentage': 1.0,
            },
          ],
          'quiz_results': [
            {
              'attempt_id': 'att-1',
              'lesson_id': 'les-water-cycle',
              'score': 1,
              'total_questions': 1,
              'skipped_count': 0,
              'completed_at': '2026-12-22T10:00:00Z',
            },
          ],
        },
      });
    }
    return _json({'detail': 'Not found: $path'}, 404);
  });
}

void main() {
  group('Single Source of Truth — Local Profile + FastAPI Learning', () {
    test('local profile & preferences persist without calling backend', () async {
      final storage = InMemoryLocalStorageService();
      final controller = DrishtiController.createApi(
        storage: storage,
        baseUrl: 'http://127.0.0.1:8000',
        httpClient: MockClient((_) async => throw Exception('No HTTP expected')),
        audioPlayer: _NoopPlayer(),
        recorderService: _NoopRecorder(),
      );

      await controller.updateProfile(
        ChildProfile(
          id: 'local-1',
          displayName: 'Aarav',
          age: 8,
          classLevel: 'Class 3',
          preferredLanguage: 'en-IN',
          createdAt: DateTime.utc(2026, 12, 22),
        ),
      );
      await controller.completeOnboarding();

      expect(controller.isReturningUser, isTrue);
      expect(controller.activeProfile?.displayName, 'Aarav');
      controller.dispose();
    });

    testWidgets('Explore mode receives simulation transitions from FastAPI',
        (tester) async {
      final controller = DrishtiController.createApi(
        baseUrl: 'http://127.0.0.1:8000',
        httpClient: _createFakeBackend(),
      );
      await tester.pumpWidget(
        DrishtiApp(
          controller: controller,
          initialLocation: '/lessons/les-water-cycle/explore',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Stage 1: Sunlight Warms the Water'), findsOneWidget);
      await tester.tap(find.text('The water will warm up'));
      await tester.pumpAndSettle();

      expect(find.text('Good prediction!'), findsOneWidget);
      expect(find.text('Water Receives Heat'), findsOneWidget);
    });

    testWidgets('Tutor sends question to FastAPI and displays backend reply',
        (tester) async {
      final controller = DrishtiController.createApi(
        baseUrl: 'http://127.0.0.1:8000',
        httpClient: _createFakeBackend(),
      );
      await tester.pumpWidget(
        DrishtiApp(controller: controller, initialLocation: '/tutor'),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Why does it rain?'));
      await tester.pumpAndSettle();

      expect(find.text('Heavy drops fall as rain.'), findsOneWidget);
      expect(find.text('Provider: mock'), findsOneWidget);
    });

    testWidgets('Tutor shows error and preserves input when FastAPI is down',
        (tester) async {
      final controller = DrishtiController.createApi(
        baseUrl: 'http://127.0.0.1:8000',
        httpClient: MockClient((_) async => throw Exception('offline')),
      );
      await tester.pumpWidget(
        DrishtiApp(controller: controller, initialLocation: '/tutor'),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Why is the sky blue?');
      final sendBtn = find.text('Send Question');
      await tester.ensureVisible(sendBtn);
      await tester.tap(sendBtn);
      await tester.pumpAndSettle();

      // Error shown, input NOT cleared, NO fabricated mock reply shown!
      expect(find.text('Something went wrong'), findsOneWidget);
      expect(find.text('Why is the sky blue?'), findsOneWidget);
    });

    testWidgets('Quiz fetches, submits, and scores strictly via FastAPI',
        (tester) async {
      final controller = DrishtiController.createApi(
        baseUrl: 'http://127.0.0.1:8000',
        httpClient: _createFakeBackend(),
      );
      await tester.pumpWidget(
        DrishtiApp(
          controller: controller,
          initialLocation: '/lessons/les-water-cycle/quiz',
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Start Quiz'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Evaporates'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Submit Answer'));
      await tester.pumpAndSettle();
      expect(find.text('Great job! That is correct.'), findsOneWidget);

      await tester.tap(find.text('Finish Quiz'));
      await tester.pumpAndSettle();
      expect(find.text('Final Score: 1 / 1'), findsOneWidget);
    });

    test('API client surfaces network failure without fallback', () async {
      final client = DrishtiApiClient(
        baseUrl: 'http://127.0.0.1:8000',
        httpClient: MockClient((_) async => throw Exception('down')),
      );
      expect(
        () => client.getJson('/api/subjects'),
        throwsA(isA<ApiException>()),
      );
    });
  });
}
