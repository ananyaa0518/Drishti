import 'dart:convert';
import 'dart:typed_data';

import 'package:drishti/core/network/drishti_api_client.dart';
import 'package:drishti/data/repositories/api_repositories.dart';
import 'package:drishti/data/repositories/drishti_scope.dart';
import 'package:drishti/services/audio_recorder_service.dart';
import 'package:drishti/services/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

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

void main() {
  group('B9 DrishtiApiClient error handling & parsing', () {
    test('handles 404, 400, invalid JSON, and network errors cleanly', () async {
      final client = DrishtiApiClient(
        baseUrl: 'http://127.0.0.1:8000',
        httpClient: MockClient((req) async {
          if (req.url.path == '/api/missing') {
            return _json({'detail': 'Not found'}, 404);
          }
          if (req.url.path == '/api/bad-json') {
            return http.Response('not-json', 200);
          }
          if (req.url.path == '/api/boom') {
            throw Exception('socket down');
          }
          return _json({'status': 'success'});
        }),
      );

      expect(
        () => client.getJson('/api/missing'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 404)
              .having((e) => e.code, 'code', 'NOT_FOUND'),
        ),
      );
      expect(
        () => client.getJson('/api/bad-json'),
        throwsA(
          isA<ApiException>().having((e) => e.code, 'code', 'INVALID_JSON'),
        ),
      );
      expect(
        () => client.getJson('/api/boom'),
        throwsA(
          isA<ApiException>().having((e) => e.code, 'code', 'NETWORK_ERROR'),
        ),
      );
    });
  });

  group('B9 API-backed repositories (Water Cycle + all 4 subjects)', () {
    test('maps /api/ endpoints cleanly across curriculum, session, sim, tutor, voice, quiz, progress',
        () async {
      final mockHttp = MockClient((req) async {
        final path = req.url.path;
        if (path == '/api/subjects') {
          return _json({
            'status': 'success',
            'subjects': [
              {
                'id': 'sub-science',
                'name': 'Science',
                'description': 'Water cycle',
                'spoken_text': 'Science spoken',
                'accessible_text': 'Science accessible',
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
                'description': 'Rain journey',
                'class_level': 'Class 3',
                'estimated_minutes': 12,
                'display_order': 1,
                'supported_languages': ['en-IN', 'hi-IN'],
                'spoken_text': 'Water Cycle spoken',
                'accessible_text': 'Water Cycle accessible',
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
              'description': 'Rain journey',
              'class_level': 'Class 3',
              'estimated_minutes': 12,
              'display_order': 1,
              'supported_languages': ['en-IN', 'hi-IN'],
              'spoken_text': 'Spoken',
              'accessible_text': 'Accessible',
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
        if (path == '/api/sessions/sess-1/simulations/les-water-cycle/actions') {
          return _json({
            'status': 'success',
            'result': {
              'is_correct_prediction': true,
              'outcome_title': 'Water Receives Heat',
              'state': {'completed': false},
            },
          });
        }
        if (path == '/api/sessions/sess-1/tutor/messages' &&
            req.method == 'POST') {
          return _json({
            'status': 'success',
            'reply': {
              'id': 'msg-1',
              'sender': 'tutor',
              'spoken_text': 'Drops fall as rain.',
              'accessible_text': 'Drops fall as rain.',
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
            },
          });
        }
        if (path == '/api/voice/transcribe') {
          return _json({
            'status': 'success',
            'result': {
              'transcript': '',
              'needs_retry': true,
              'provider': 'mock',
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
                  'options': ['Evaporates', 'Freezes'],
                },
              ],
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
                  'score': 4,
                  'total_questions': 4,
                  'skipped_count': 0,
                  'completed_at': '2026-12-22T09:00:00Z',
                },
              ],
            },
          });
        }
        return _json({'detail': 'Unexpected path: $path'}, 404);
      });

      final controller = DrishtiController.createApi(
        baseUrl: 'http://127.0.0.1:8000',
        httpClient: mockHttp,
        audioPlayer: _NoopPlayer(),
        recorderService: _NoopRecorder(),
      );

      final subjects = await controller.curriculumRepository.getSubjects();
      expect(subjects.first.name, 'Science');

      final lessons = await controller.curriculumRepository
          .getLessonsBySubject('sub-science');
      expect(lessons.first.title, 'Water Cycle');

      final content = await controller.curriculumRepository
          .getLessonContent('les-water-cycle');
      expect(content?.sections, hasLength(1));

      final session = await controller.sessionRepository
          .createSession(lessonId: 'les-water-cycle');
      expect(session['id'], 'sess-1');

      final simResult = await controller.simulationRepository.applyAction(
        sessionId: 'sess-1',
        lessonId: 'les-water-cycle',
        action: 'predict',
        predictionId: 'warm_up',
      );
      expect(simResult['is_correct_prediction'], isTrue);

      final reply = await controller.tutorRepository.ask(
        sessionId: 'sess-1',
        messageText: 'Why does it rain?',
      );
      expect(reply['provider'], 'mock');

      final tts = await controller.voiceRepository
          .synthesize(spokenText: 'Hello');
      expect(tts['provider'], 'mock');
      expect(tts['audio_available'], isFalse);

      final stt = await controller.voiceRepository.transcribe();
      expect(stt['needs_retry'], isTrue);

      final questions = await controller.quizRepository
          .getQuestionsForLesson('les-water-cycle');
      expect(questions.first.correctAnswer, isEmpty); // never sent by backend

      final progress = await controller.progressRepository.getProgress('');
      expect(progress.first.isCompleted, isTrue);

      final quizResults = await controller.quizRepository.getQuizResults('');
      expect(quizResults.first.score, 4);

      expect(controller.curriculumRepository, isA<ApiCurriculumRepository>());
      controller.dispose();
    });
  });
}
