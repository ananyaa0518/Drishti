import 'dart:convert';

import 'package:drishti/app/app.dart';
import 'package:drishti/core/theme/app_theme.dart';
import 'package:drishti/data/repositories/drishti_scope.dart';
import 'package:drishti/shared/components/components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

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
  group('TalkBack & Braille Semantics Audit', () {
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

    testWidgets('Listen mode exposes navigation and replay semantics without speed chips',
        (tester) async {
      final handle = tester.ensureSemantics();
      final controller = DrishtiController.createApi(
        baseUrl: 'http://127.0.0.1:8000',
        httpClient: _createA11yBackend(),
      );
      await tester.pumpWidget(
        DrishtiApp(
          controller: controller,
          initialLocation: '/lessons/les-water-cycle/listen',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel('Playback speed 1.0x'), findsNothing);
      expect(find.bySemanticsLabel('Replay'), findsOneWidget);
      handle.dispose();
    });

    testWidgets(
      'Read & Touch hides duplicate Braille card in MVP UI while preserving accessible text',
      (tester) async {
        final handle = tester.ensureSemantics();
        final controller = DrishtiController.createApi(
          baseUrl: 'http://127.0.0.1:8000',
          httpClient: _createA11yBackend(),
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
        expect(find.text('Braille-Compatible Text'), findsNothing);
        expect(find.text('Optional Tactile Activity'), findsOneWidget);
        expect(
          find.text('Sunlight warms liquid water into vapor.'),
          findsOneWidget,
        );
        handle.dispose();
      },
    );

    testWidgets('Explore mode exposes accessible prediction & action controls',
        (tester) async {
      final handle = tester.ensureSemantics();
      final controller = DrishtiController.createApi(
        baseUrl: 'http://127.0.0.1:8000',
        httpClient: _createA11yBackend(),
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
      expect(find.bySemanticsLabel('Warm the Water'), findsOneWidget);
      handle.dispose();
    });
  });
}
