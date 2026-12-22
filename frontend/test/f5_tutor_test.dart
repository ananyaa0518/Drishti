import 'package:drishti/app/app.dart';
import 'package:drishti/core/constants/app_constants.dart';
import 'package:drishti/data/repositories/drishti_scope.dart';
import 'package:drishti/features/tutor/mock_tutor_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('MockTutorService matching & bilingual support', () {
    final tutor = MockTutorService();

    test('matches lesson-specific questions across all 4 lessons', () async {
      final wc = await tutor.ask(
        question: 'What is evaporation?',
        lessonId: 'les-water-cycle',
      );
      expect(wc.matched, isTrue);
      expect(wc.accessibleText.toLowerCase(), contains('vapor'));

      final frac = await tutor.ask(
        question: 'What is one half?',
        lessonId: 'les-fractions',
      );
      expect(frac.matched, isTrue);
      expect(frac.accessibleText.toLowerCase(), contains('half'));

      final hindi = await tutor.ask(
        question: 'Who is the main character?',
        lessonId: 'les-hindi-story',
      );
      expect(hindi.matched, isTrue);
      expect(hindi.accessibleText.toLowerCase(), contains('sparrow'));

      final eng = await tutor.ask(
        question: 'Can you use this word in a sentence?',
        lessonId: 'les-english-vocab',
      );
      expect(eng.matched, isTrue);
      expect(eng.accessibleText.toLowerCase(), contains('gentle rain'));
    });

    test('returns Hindi response when language is hi-IN', () async {
      final reply = await tutor.ask(
        question: 'बादल कैसे बनते हैं?',
        lessonId: 'les-water-cycle',
        language: AppConstants.languageHindi,
      );
      expect(reply.matched, isTrue);
      expect(reply.language, AppConstants.languageHindi);
      expect(reply.accessibleText, contains('बादल'));
    });

    test('returns helpful fallback when no match is found', () async {
      final reply = await tutor.ask(
        question: 'What is the distance to Mars?',
        lessonId: 'les-water-cycle',
      );
      expect(reply.matched, isFalse);
      expect(reply.accessibleText.toLowerCase(), contains('suggested questions'));
    });
  });

  group('F5 Tutor UI, voice simulation & context preservation', () {
    testWidgets('renders tutor screen and answers typed & voice mock questions',
        (tester) async {
      final controller = DrishtiController.createMock();
      await tester.pumpWidget(
        DrishtiApp(controller: controller, initialLocation: '/tutor'),
      );
      await tester.pumpAndSettle();

      expect(find.text('Drishti Tutor (Mock)'), findsOneWidget);
      expect(find.text('Ready to help'), findsOneWidget);

      // Simulate voice question
      await tester.tap(find.text('Ask Tutor by Voice (Mock)'));
      await tester.pump();
      expect(find.textContaining('Listening'), findsWidgets);
      await tester.pumpAndSettle();
      expect(find.text('Here is your answer'), findsOneWidget);
      expect(find.text('Replay Response (Mock Audio)'), findsOneWidget);

      // Typed question submission
      await tester.enterText(
        find.byType(TextField),
        'Why does it rain?',
      );
      final sendBtn = find.text('Send Question');
      await tester.ensureVisible(sendBtn);
      await tester.tap(sendBtn);
      await tester.pumpAndSettle();
      expect(find.textContaining('Gravity pulls'), findsOneWidget);
    });

    testWidgets('closing tutor preserves Explore simulation stage and state',
        (tester) async {
      final controller = DrishtiController.createMock();
      await tester.pumpWidget(
        DrishtiApp(
          controller: controller,
          initialLocation: '/lessons/les-water-cycle/explore',
        ),
      );
      await tester.pumpAndSettle();

      // Advance simulation to Stage 2
      final warmBtn = find.text('Warm the Water');
      await tester.ensureVisible(warmBtn);
      await tester.tap(warmBtn);
      await tester.pumpAndSettle();

      final nextBtn = find.text('Next Stage');
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();
      expect(find.text('Stage 2: Evaporation'), findsOneWidget);

      // Open Tutor from Explore mode
      final askTutorBtn = find.text('Ask AI Tutor');
      await tester.ensureVisible(askTutorBtn);
      await tester.tap(askTutorBtn);
      await tester.pumpAndSettle();
      expect(find.text('Drishti Tutor (Mock)'), findsOneWidget);

      // Close Tutor and confirm Stage 2 is preserved!
      final closeBtn = find.text('Close Tutor');
      await tester.ensureVisible(closeBtn);
      await tester.tap(closeBtn);
      await tester.pumpAndSettle();
      expect(find.text('Stage 2: Evaporation'), findsOneWidget);
    });
  });
}
