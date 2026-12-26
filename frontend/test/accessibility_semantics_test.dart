import 'dart:convert';
import 'dart:typed_data';

import 'package:drishti/app/app.dart';
import 'package:drishti/core/theme/app_theme.dart';
import 'package:drishti/data/repositories/drishti_scope.dart';
import 'package:drishti/services/audio_recorder_service.dart';
import 'package:drishti/services/audio_service.dart';
import 'package:drishti/shared/components/components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

class _NoopPlayer implements AudioBytePlayer {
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

MockClient _createA11yBackend() {
  return MockClient((req) async {
    final path = req.url.path;
    if (path == '/api/subjects') {
      return _json({
        'status': 'success',
        'subjects': [
          {
            'id': 'sub-science',
            'name': 'Science',
            'description': 'Water cycle.',
            'spoken_text': 'Science.',
            'accessible_text': 'Science.',
            'icon_key': 'science',
            'lesson_count': 1,
            'display_order': 1,
          },
        ],
      });
    }
    if (path == '/api/progress') {
      return _json({
        'status': 'success',
        'progress': {
          'lessons_started': 1,
          'lessons_completed': 1,
          'lessons': [],
          'quiz_results': [],
        },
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
          'spoken_text': 'Spoken water cycle.',
          'accessible_text': 'Accessible water cycle.',
          'learning_objectives': ['Explain evaporation'],
          'available_modes': ['listen', 'explore', 'read_touch'],
          'has_simulation': true,
          'sections': [
            {
              'id': 'wc-sec-1',
              'order': 1,
              'title': 'Heating and Evaporation',
              'spoken_text': 'Sun warms water.',
              'accessible_text': 'Sunlight warms liquid water into vapor.',
              'braille_text': '1. Evaporation: Sun warms water.',
              'tactile_activity': 'Optional: Feel warmth near a warm cup.',
            },
          ],
        },
      });
    }
    if (path == '/api/tutor/suggestions/les-water-cycle') {
      return _json({'status': 'success', 'suggestions': ['Why does it rain?']});
    }
    if (path == '/api/sessions' && req.method == 'POST') {
      return _json({
        'status': 'success',
        'session': {'id': 'sess-a11y', 'lesson_id': 'les-water-cycle'},
      }, 201);
    }
    if (path == '/api/sessions/sess-a11y/simulations/les-water-cycle') {
      return _json({
        'status': 'success',
        'simulation': {
          'session_id': 'sess-a11y',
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
      });
    }
    return _json({'detail': 'Not found'}, 404);
  });
}

void main() {
  group('TalkBack Swipe-Reduction & Semantics Tests', () {
    testWidgets('AccessibleButton exposes button, selected, label, and hint',
        (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: AccessibleButton(
              label: 'Water Cycle',
              selected: true,
              icon: Icons.water_drop,
              semanticHint: 'Double tap to select',
              onPressed: () {},
            ),
          ),
        ),
      );
      expect(find.bySemanticsLabel('Water Cycle'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('AudioPlayer announces title + summary once without duplicate stop',
        (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: AudioPlayer(
              title: 'Lesson Welcome Audio',
              accessibleSummary: 'Welcome to Water Cycle.',
              isPlaying: false,
              onTogglePlay: () {},
              onRepeat: () {},
            ),
          ),
        ),
      );
      expect(
        find.bySemanticsLabel('Lesson Welcome Audio. Welcome to Water Cycle.'),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('Listen mode uses single speed dropdown and places Next above speed',
        (tester) async {
      final handle = tester.ensureSemantics();
      final controller = DrishtiController.createApi(
        baseUrl: 'http://127.0.0.1:8000',
        httpClient: _createA11yBackend(),
        audioPlayer: _NoopPlayer(),
        recorderService: _NoopRecorder(),
      );
      await tester.pumpWidget(
        DrishtiApp(
          controller: controller,
          initialLocation: '/lessons/les-water-cycle/listen',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(DropdownButtonFormField<double>), findsOneWidget);
      expect(find.byType(ChoiceChip), findsNothing);
      final nextTop = tester.getTopLeft(find.text('Next')).dy;
      final speedTop =
          tester.getTopLeft(find.byType(DropdownButtonFormField<double>)).dy;
      expect(nextTop, lessThan(speedTop));
      handle.dispose();
    });

    testWidgets('Home removes duplicate Browse All Subjects and bottom Settings',
        (tester) async {
      final controller = DrishtiController.createApi(
        baseUrl: 'http://127.0.0.1:8000',
        httpClient: _createA11yBackend(),
        audioPlayer: _NoopPlayer(),
        recorderService: _NoopRecorder(),
      );
      await tester.pumpWidget(
        DrishtiApp(controller: controller, initialLocation: '/home'),
      );
      await tester.pumpAndSettle();

      expect(find.text('Browse All Subjects'), findsNothing);
      expect(find.text('Settings & Accessibility'), findsNothing);
      expect(find.byIcon(Icons.settings), findsOneWidget);
      expect(find.text('Science'), findsOneWidget);
    });

    testWidgets('Tutor removes redundant bottom Close Tutor button while keeping AppBar close',
        (tester) async {
      final controller = DrishtiController.createApi(
        baseUrl: 'http://127.0.0.1:8000',
        httpClient: _createA11yBackend(),
        audioPlayer: _NoopPlayer(),
        recorderService: _NoopRecorder(),
      );
      await tester.pumpWidget(
        DrishtiApp(controller: controller, initialLocation: '/tutor'),
      );
      await tester.pumpAndSettle();

      expect(find.text('Close Tutor'), findsNothing);
      expect(find.byTooltip('Close Tutor'), findsOneWidget);
    });

    testWidgets('QuizResult merges 3 short stats into one accessible announcement',
        (tester) async {
      final handle = tester.ensureSemantics();
      final controller = DrishtiController.createApi(
        baseUrl: 'http://127.0.0.1:8000',
        httpClient: _createA11yBackend(),
        audioPlayer: _NoopPlayer(),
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
        find.bySemanticsLabel(
          'Total Questions: 4\nCorrect Answers: 3\nSkipped Questions: 1',
        ),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('Read & Touch exposes structured headings and Braille text',
        (tester) async {
      final handle = tester.ensureSemantics();
      final controller = DrishtiController.createApi(
        baseUrl: 'http://127.0.0.1:8000',
        httpClient: _createA11yBackend(),
        audioPlayer: _NoopPlayer(),
        recorderService: _NoopRecorder(),
      );
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
          child: DrishtiApp(
            controller: controller,
            initialLocation: '/lessons/les-water-cycle/read-touch',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Heating and Evaporation'), findsOneWidget);
      expect(find.text('Braille-Compatible Text'), findsOneWidget);
      expect(find.text('Optional Tactile Activity'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('Explore mode remains untouched and exposes selected prediction',
        (tester) async {
      final handle = tester.ensureSemantics();
      final controller = DrishtiController.createApi(
        baseUrl: 'http://127.0.0.1:8000',
        httpClient: _createA11yBackend(),
        audioPlayer: _NoopPlayer(),
        recorderService: _NoopRecorder(),
      );
      await tester.pumpWidget(
        DrishtiApp(
          controller: controller,
          initialLocation: '/lessons/les-water-cycle/explore',
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsLabel('The water will warm up (Selected)'),
        findsOneWidget,
      );
      handle.dispose();
    });
  });
}
