import 'package:drishti/app/app.dart';
import 'package:drishti/data/mock/mock_lesson_content.dart';
import 'package:drishti/data/models/activity_checkpoint.dart';
import 'package:drishti/data/repositories/drishti_scope.dart';
import 'package:drishti/features/learning/simulation_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SimulationEngine deterministic transitions', () {
    test('steps through all 5 Water Cycle stages and tracks predictions', () {
      final stages =
          MockLessonContentData.byLessonId['les-water-cycle']!.simulationStages;
      final engine = SimulationEngine(stages: stages);

      expect(engine.currentStage.id, 'heating');
      expect(engine.isCompleted, isFalse);

      final wrong = engine.selectPrediction('turn_ice');
      expect(wrong?.isCorrect, isFalse);
      expect(wrong?.feedback, isNotEmpty);

      final right = engine.selectPrediction('warm_up');
      expect(right?.isCorrect, isTrue);

      engine.performAction();
      expect(engine.actionExecuted, isTrue);

      expect(engine.nextStage(), isTrue);
      expect(engine.currentStage.id, 'evaporation');
      expect(engine.actionExecuted, isFalse);

      expect(engine.nextStage(), isTrue);
      expect(engine.currentStage.id, 'cooling');

      expect(engine.nextStage(), isTrue);
      expect(engine.currentStage.id, 'condensation');

      expect(engine.nextStage(), isTrue);
      expect(engine.currentStage.id, 'precipitation');

      expect(engine.nextStage(), isFalse);
      expect(engine.isCompleted, isTrue);

      engine.reset();
      expect(engine.currentStage.id, 'heating');
      expect(engine.isCompleted, isFalse);
    });
  });

  group('F4 Learning Modes UI & Checkpoints', () {
    testWidgets('mode selection displays Listen, Explore, and Read & Touch',
        (tester) async {
      final controller = DrishtiController.createMock();
      await tester.pumpWidget(
        DrishtiApp(
          controller: controller,
          initialLocation: '/lessons/les-water-cycle/mode',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Listen'), findsOneWidget);
      expect(find.text('Explore'), findsOneWidget);
      expect(find.text('Read & Touch'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'Listen mode\.')), findsOneWidget);
    });

    testWidgets('Listen mode supports playback toggle, next/prev, and checkpoint',
        (tester) async {
      final controller = DrishtiController.createMock();
      await tester.pumpWidget(
        DrishtiApp(
          controller: controller,
          initialLocation: '/lessons/les-water-cycle/listen',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Heating & Evaporation'), findsOneWidget);
      expect(find.text('Play'), findsOneWidget);

      await tester.tap(find.text('Play'));
      await tester.pumpAndSettle();
      expect(find.text('Pause'), findsOneWidget);

      await tester.tap(find.text('Pause'));
      await tester.pumpAndSettle();
      expect(find.text('Resume'), findsOneWidget);

      final nextBtn = find.text('Next');
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();

      expect(find.text('Cooling & Condensation'), findsOneWidget);

      final saved =
          await controller.progressRepository.getCheckpoint('les-water-cycle');
      expect(saved?.learningMode, 'listen');
      expect(saved?.sectionIndex, 1);
    });

    testWidgets('Explore mode runs prediction, feedback, action, and next stage',
        (tester) async {
      final controller = DrishtiController.createMock();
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
      expect(find.textContaining('Good prediction!'), findsOneWidget);

      final actionBtn = find.text('Warm the Water');
      await tester.ensureVisible(actionBtn);
      await tester.tap(actionBtn);
      await tester.pumpAndSettle();
      expect(find.text('Water Receives Heat'), findsOneWidget);

      final nextStageBtn = find.text('Next Stage');
      await tester.ensureVisible(nextStageBtn);
      await tester.tap(nextStageBtn);
      await tester.pumpAndSettle();
      expect(find.text('Stage 2: Evaporation'), findsOneWidget);

      final saved =
          await controller.progressRepository.getCheckpoint('les-water-cycle');
      expect(saved?.learningMode, 'explore');
      expect(saved?.simulationStageId, 'evaporation');
    });

    testWidgets('Read & Touch navigates sections and shows Braille disclaimer',
        (tester) async {
      final controller = DrishtiController.createMock();
      await tester.pumpWidget(
        DrishtiApp(
          controller: controller,
          initialLocation: '/lessons/les-water-cycle/read-touch',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Heating & Evaporation'), findsOneWidget);
      expect(find.text('Braille-Compatible Text'), findsOneWidget);
      expect(
        find.textContaining('does not generate physical Braille automatically'),
        findsOneWidget,
      );

      final nextBtn = find.text('Next');
      await tester.ensureVisible(nextBtn);
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();
      expect(find.text('Cooling & Condensation'), findsOneWidget);
    });

    testWidgets('mode selection displays Resume card when checkpoint exists',
        (tester) async {
      final controller = DrishtiController.createMock();
      await controller.progressRepository.saveCheckpoint(
        ActivityCheckpoint(
          lessonId: 'les-water-cycle',
          learningMode: 'explore',
          sectionIndex: 2,
          simulationStageId: 'cooling',
          updatedAt: DateTime.utc(2026, 12, 21),
        ),
      );

      await tester.pumpWidget(
        DrishtiApp(
          controller: controller,
          initialLocation: '/lessons/les-water-cycle/mode',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Resume Explore'), findsOneWidget);
      expect(find.text('Resume Activity'), findsOneWidget);
    });
  });
}
