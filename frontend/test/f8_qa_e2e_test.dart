import 'package:drishti/app/app.dart';
import 'package:drishti/core/storage/local_storage_service.dart';
import 'package:drishti/data/repositories/drishti_scope.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('F8 End-to-End QA & Stabilization', () {
    testWidgets(
      'completing Listen last section + Quiz marks lesson 100% completed on Progress Dashboard',
      (tester) async {
        final storage = InMemoryLocalStorageService();
        final controller = DrishtiController.createMock(storage: storage);

        await tester.pumpWidget(
          DrishtiApp(
            controller: controller,
            initialLocation: '/lessons/les-fractions/listen',
          ),
        );
        await tester.pumpAndSettle();

        // Fractions has 1 section -> mark mode completed explicitly via Explore/Listen finish
        await controller.progressRepository.recordModeCompleted(
          lessonId: 'les-fractions',
          lessonTitle: 'Fractions',
          learningMode: 'listen',
        );

        // Start & complete quiz
        await tester.pumpWidget(
          DrishtiApp(
            key: UniqueKey(),
            controller: controller,
            initialLocation: '/lessons/les-fractions/quiz',
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Start Quiz'));
        await tester.pumpAndSettle();

        // Q1 correct
        await tester.tap(find.text('Equal parts of a whole'));
        await tester.pumpAndSettle();
        final submit1 = find.text('Submit Answer');
        await tester.ensureVisible(submit1);
        await tester.tap(submit1);
        await tester.pumpAndSettle();
        final next1 = find.text('Next Question');
        await tester.ensureVisible(next1);
        await tester.tap(next1);
        await tester.pumpAndSettle();

        // Q2 incorrect -> Retry -> Correct
        await tester.tap(find.text('Two whole items'));
        await tester.pumpAndSettle();
        final submit2Wrong = find.text('Submit Answer');
        await tester.ensureVisible(submit2Wrong);
        await tester.tap(submit2Wrong);
        await tester.pumpAndSettle();
        final retryBtn = find.text('Retry Question');
        expect(retryBtn, findsOneWidget);
        await tester.ensureVisible(retryBtn);
        await tester.tap(retryBtn);
        await tester.pumpAndSettle();
        await tester.tap(find.text('One out of two equal parts'));
        await tester.pumpAndSettle();
        final submit2Right = find.text('Submit Answer');
        await tester.ensureVisible(submit2Right);
        await tester.tap(submit2Right);
        await tester.pumpAndSettle();
        final next2 = find.text('Next Question');
        await tester.ensureVisible(next2);
        await tester.tap(next2);
        await tester.pumpAndSettle();

        // Q3 skip
        final skip3 = find.text('Skip Question');
        await tester.ensureVisible(skip3);
        await tester.tap(skip3);
        await tester.pumpAndSettle();

        // Result screen verifies 2/3 correct, 1 skipped
        expect(find.text('Final Score: 2 / 3'), findsOneWidget);
        expect(find.text('1'), findsWidgets);

        final progressList = await controller.progressRepository.getProgress('');
        final fractionsProgress =
            progressList.firstWhere((p) => p.lessonId == 'les-fractions');
        expect(fractionsProgress.isCompleted, isTrue);
        expect(fractionsProgress.progressPercentage, closeTo(1.0, 0.001));
      },
    );

    testWidgets('unexpected route renders accessible error fallback',
        (tester) async {
      final controller = DrishtiController.createMock();
      await tester.pumpWidget(
        DrishtiApp(
          controller: controller,
          initialLocation: '/does-not-exist',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Page Not Found'), findsOneWidget);
      expect(find.text('Return to Home'), findsOneWidget);
    });

    testWidgets('missing lesson & empty quiz recover gracefully',
        (tester) async {
      final controller = DrishtiController.createMock();
      await tester.pumpWidget(
        DrishtiApp(
          controller: controller,
          initialLocation: '/lessons/missing-lesson/intro',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Lesson Not Found'), findsOneWidget);

      await tester.pumpWidget(
        DrishtiApp(
          key: UniqueKey(),
          controller: controller,
          initialLocation: '/lessons/missing-lesson/quiz',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('No Quiz Available'), findsOneWidget);
    });

    testWidgets('Home and Learning Mode render cleanly under 1.5x text scaling',
        (tester) async {
      final controller = DrishtiController.createMock();
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
          child: DrishtiApp(
            controller: controller,
            initialLocation: '/lessons/les-water-cycle/mode',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Listen'), findsOneWidget);
      expect(find.text('Explore'), findsOneWidget);
      expect(find.text('Read & Touch'), findsOneWidget);
    });
  });
}
