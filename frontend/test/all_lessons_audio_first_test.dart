import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:drishti/app/app.dart';
import 'package:drishti/data/repositories/drishti_scope.dart';
import 'package:drishti/features/lessons/widgets/lesson_intro_card.dart';
import 'package:drishti/services/audio_recorder_service.dart';
import 'package:drishti/services/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _LessonTestPlayer implements AudioBytePlayer {
  final StreamController<bool> _ctrl = StreamController<bool>.broadcast();
  int playCalls = 0;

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

final _fourLessons = <String, Map<String, dynamic>>{
  'les-water-cycle': {
    'id': 'les-water-cycle',
    'subject_id': 'sub-science',
    'title': 'Water Cycle',
    'description': 'Rain journey.',
    'class_level': 'Class 3',
    'estimated_minutes': 12,
    'display_order': 1,
    'supported_languages': ['en-IN', 'hi-IN'],
    'spoken_text': 'Welcome to Water Cycle.',
    'accessible_text': 'Water Cycle intro.',
    'learning_objectives': ['Explain evaporation'],
    'available_modes': ['listen', 'explore', 'read_touch'],
    'has_simulation': true,
    'sections': [
      {
        'id': 'wc-sec-1',
        'order': 1,
        'title': 'Heating & Evaporation',
        'spoken_text': 'Sunlight warms water into vapor.',
        'accessible_text': 'Sunlight warms water into vapor.',
        'braille_text': '1. Evaporation.',
      },
      {
        'id': 'wc-sec-2',
        'order': 2,
        'title': 'Cooling & Condensation',
        'spoken_text': 'Vapor cools to form clouds.',
        'accessible_text': 'Vapor cools to form clouds.',
        'braille_text': '2. Condensation.',
      },
    ],
  },
  'les-fractions': {
    'id': 'les-fractions',
    'subject_id': 'sub-math',
    'title': 'Understanding Fractions',
    'description': 'Equal parts of a whole.',
    'class_level': 'Class 3',
    'estimated_minutes': 10,
    'display_order': 1,
    'supported_languages': ['en-IN', 'hi-IN'],
    'spoken_text': 'Welcome to Fractions.',
    'accessible_text': 'Fractions intro.',
    'learning_objectives': ['Identify halves and quarters'],
    'available_modes': ['listen', 'explore', 'read_touch'],
    'has_simulation': true,
    'sections': [
      {
        'id': 'fr-sec-1',
        'order': 1,
        'title': 'One Whole and Two Halves',
        'spoken_text': 'Two equal halves make one whole roti.',
        'accessible_text': 'Two equal halves make one whole roti.',
        'braille_text': '1. Halves.',
      },
      {
        'id': 'fr-sec-2',
        'order': 2,
        'title': 'Four Equal Quarters',
        'spoken_text': 'Four equal quarters make one whole.',
        'accessible_text': 'Four equal quarters make one whole.',
        'braille_text': '2. Quarters.',
      },
    ],
  },
  'les-hindi-story': {
    'id': 'les-hindi-story',
    'subject_id': 'sub-hindi',
    'title': 'कहानी की समझ',
    'description': 'दयालु गौरैया की कहानी।',
    'class_level': 'Class 3',
    'estimated_minutes': 10,
    'display_order': 1,
    'supported_languages': ['hi-IN', 'en-IN'],
    'spoken_text': 'दयालु गौरैया की कहानी में आपका स्वागत है।',
    'accessible_text': 'दयालु गौरैया की कहानी।',
    'learning_objectives': ['मुख्य पात्र की पहचान करें'],
    'available_modes': ['listen', 'explore', 'read_touch'],
    'has_simulation': false,
    'sections': [
      {
        'id': 'hi-sec-1',
        'order': 1,
        'title': 'दयालु गौरैया',
        'spoken_text': 'एक छोटी गौरैया ने अपने दोस्त की मदद की।',
        'accessible_text': 'एक छोटी गौरैया ने अपने दोस्त की मदद की।',
        'braille_text': '1. दयालु गौरैया।',
      },
      {
        'id': 'hi-sec-2',
        'order': 2,
        'title': 'हमने क्या सीखा',
        'spoken_text': 'दूसरों की मदद करना अच्छी बात है।',
        'accessible_text': 'दूसरों की मदद करना अच्छी बात है।',
        'braille_text': '2. सीख।',
      },
    ],
  },
  'les-english-vocab': {
    'id': 'les-english-vocab',
    'subject_id': 'sub-english',
    'title': 'Vocabulary and Sentences',
    'description': 'Build simple sentences.',
    'class_level': 'Class 3',
    'estimated_minutes': 10,
    'display_order': 1,
    'supported_languages': ['en-IN', 'hi-IN'],
    'spoken_text': 'Welcome to Vocabulary and Sentences.',
    'accessible_text': 'Vocabulary intro.',
    'learning_objectives': ['Use describing words'],
    'available_modes': ['listen', 'explore', 'read_touch'],
    'has_simulation': false,
    'sections': [
      {
        'id': 'en-sec-1',
        'order': 1,
        'title': 'Describing Words',
        'spoken_text': 'Words like soft and bright describe things.',
        'accessible_text': 'Words like soft and bright describe things.',
        'braille_text': '1. Describing words.',
      },
      {
        'id': 'en-sec-2',
        'order': 2,
        'title': 'Using Words in Sentences',
        'spoken_text': 'The bright sun warms the park.',
        'accessible_text': 'The bright sun warms the park.',
        'braille_text': '2. Sentences.',
      },
    ],
  },
};

MockClient _createAllLessonsBackend({
  List<String>? synthesizedTexts,
  bool failTts = false,
}) {
  final wavB64 = base64Encode(Uint8List.fromList([82, 73, 70, 70, 1, 2]));
  return MockClient((req) async {
    final path = req.url.path;
    if (path == '/api/voice/synthesize') {
      final body = jsonDecode(req.body) as Map<String, dynamic>;
      synthesizedTexts?.add(body['spoken_text'] as String? ?? '');
      if (failTts) return _json({'detail': 'TTS down'}, 503);
      return _json({
        'status': 'success',
        'result': {
          'audio_available': true,
          'audio_base64': wavB64,
          'provider': 'sarvam',
        },
      });
    }
    if (path.startsWith('/api/lesson/')) {
      final id = path.replaceFirst('/api/lesson/', '');
      final lesson = _fourLessons[id];
      if (lesson != null) {
        return _json({'status': 'success', 'lesson': lesson});
      }
    }
    if (path == '/api/sessions' && req.method == 'POST') {
      return _json({
        'status': 'success',
        'session': {'id': 'sess-all', 'lesson_id': 'les-water-cycle'},
      }, 201);
    }
    return _json({'detail': 'Not found'}, 404);
  });
}

void main() {
  for (final entry in _fourLessons.entries) {
    final lessonId = entry.key;
    final sections = (entry.value['sections'] as List<dynamic>)
        .cast<Map<String, dynamic>>();
    final sec1 = sections[0];
    final sec2 = sections[1];

    testWidgets(
      'Audio-first Listen Mode works for $lessonId (${entry.value['title']})',
      (tester) async {
        final synthesized = <String>[];
        final player = _LessonTestPlayer();
        final controller = DrishtiController.createApi(
          baseUrl: 'http://127.0.0.1:8000',
          httpClient: _createAllLessonsBackend(synthesizedTexts: synthesized),
          audioPlayer: player,
          recorderService: _NoopRecorder(),
        );

        await tester.pumpWidget(
          DrishtiApp(
            controller: controller,
            initialLocation: '/lessons/$lessonId/listen',
          ),
        );
        await tester.pumpAndSettle();

        // Auto-narrates section 1, hides long paragraph, no big Play Audio
        expect(synthesized, contains(sec1['spoken_text'] as String));
        expect(find.text(sec1['title'] as String), findsOneWidget);
        expect(find.text(sec1['spoken_text'] as String), findsNothing);
        expect(find.text('Play Audio'), findsNothing);
        expect(find.text('Playing'), findsOneWidget);
        expect(find.text('Pause'), findsOneWidget);

        // Pause -> Resume -> Complete -> Done + Replay
        await tester.tap(find.text('Pause'));
        await tester.pumpAndSettle();
        expect(find.text('Paused'), findsOneWidget);
        expect(find.text('Resume'), findsOneWidget);

        await tester.tap(find.text('Resume'));
        await tester.pumpAndSettle();
        expect(find.text('Playing'), findsOneWidget);

        player.complete();
        await tester.pumpAndSettle();
        expect(find.text('Done'), findsOneWidget);
        expect(find.text('Replay'), findsOneWidget);

        // Next auto-narrates section 2
        await tester.ensureVisible(find.text('Next'));
        await tester.tap(find.text('Next'));
        await tester.pumpAndSettle();
        expect(synthesized, contains(sec2['spoken_text'] as String));
        expect(find.text(sec2['title'] as String), findsOneWidget);

        // Speed chips removed from learning screens
        expect(find.text('0.75x'), findsNothing);
        expect(find.text('1.0x'), findsNothing);
        expect(find.text('1.25x'), findsNothing);
      },
    );
  }

  testWidgets(
    'TTS failure shows accessible spoken text fallback in Listen Mode',
    (tester) async {
      final controller = DrishtiController.createApi(
        baseUrl: 'http://127.0.0.1:8000',
        httpClient: _createAllLessonsBackend(failTts: true),
        audioPlayer: _LessonTestPlayer(),
        recorderService: _NoopRecorder(),
      );

      await tester.pumpWidget(
        DrishtiApp(
          controller: controller,
          initialLocation: '/lessons/les-fractions/listen',
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Two equal halves make one whole roti.'),
        findsOneWidget,
      );
      expect(find.text('Replay'), findsOneWidget);
    },
  );

  for (final entry in _fourLessons.entries) {
    final lessonId = entry.key;
    final lesson = entry.value;
    testWidgets(
      'Simplified LessonIntro card works for $lessonId without description or Replay',
      (tester) async {
        final synthesized = <String>[];
        final player = _LessonTestPlayer();
        final controller = DrishtiController.createApi(
          baseUrl: 'http://127.0.0.1:8000',
          httpClient: _createAllLessonsBackend(synthesizedTexts: synthesized),
          audioPlayer: player,
          recorderService: _NoopRecorder(),
        );

        await tester.pumpWidget(
          DrishtiApp(
            controller: controller,
            initialLocation: '/lessons/$lessonId/intro',
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(LessonIntroCard), findsOneWidget);
        expect(find.text(lesson['title'] as String), findsOneWidget);
        expect(find.text(lesson['class_level'] as String), findsOneWidget);
        expect(find.text(lesson['description'] as String), findsNothing);
        expect(find.text('Replay'), findsNothing);
        expect(find.text('Start Learning'), findsOneWidget);
        expect(find.textContaining('minutes'), findsNothing);
        expect(find.text('What You Will Learn'), findsNothing);
        expect(find.text('Optional Tactile Preparation'), findsNothing);
        expect(find.text('Lesson Welcome Audio'), findsNothing);
        expect(synthesized, contains(lesson['spoken_text'] as String));

        // Start Learning is outside LessonIntroCard
        expect(
          find.descendant(
            of: find.byType(LessonIntroCard),
            matching: find.text('Start Learning'),
          ),
          findsNothing,
        );
      },
    );
  }

  testWidgets(
    'Listen Mode hides percentage progress label while keeping section count',
    (tester) async {
      final controller = DrishtiController.createApi(
        baseUrl: 'http://127.0.0.1:8000',
        httpClient: _createAllLessonsBackend(),
        audioPlayer: _LessonTestPlayer(),
        recorderService: _NoopRecorder(),
      );

      await tester.pumpWidget(
        DrishtiApp(
          controller: controller,
          initialLocation: '/lessons/les-water-cycle/listen',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Section 1 of 2'), findsOneWidget);
      expect(find.textContaining('%'), findsNothing);
    },
  );
}
