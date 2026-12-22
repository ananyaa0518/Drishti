import 'package:drishti/app/app.dart';
import 'package:drishti/core/storage/local_storage_service.dart';
import 'package:drishti/data/models/activity_checkpoint.dart';
import 'package:drishti/data/models/child_profile.dart';
import 'package:drishti/data/models/quiz_result.dart';
import 'package:drishti/data/repositories/drishti_scope.dart';
import 'package:drishti/data/repositories/mock_repositories.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('F7 Progress Repository & Completion Rules', () {
    test('keeps started, mode completed, quiz completed, and lesson completed separate',
        () async {
      final storage = InMemoryLocalStorageService();
      final repo = MockProgressRepository(storage);

      // 1. Start lesson -> in_progress (20%)
      final started = await repo.recordLessonStarted(
        lessonId: 'les-water-cycle',
        lessonTitle: 'Water Cycle',
      );
      expect(started.started, isTrue);
      expect(started.isCompleted, isFalse);
      expect(started.progressPercentage, closeTo(0.2, 0.001));

      // 2. Complete a learning mode -> STILL not lesson completed (60%)
      final modeDone = await repo.recordModeCompleted(
        lessonId: 'les-water-cycle',
        lessonTitle: 'Water Cycle',
        learningMode: 'explore',
      );
      expect(modeDone.completedModes, contains('explore'));
      expect(modeDone.quizCompleted, isFalse);
      expect(modeDone.isCompleted, isFalse);
      expect(modeDone.progressPercentage, closeTo(0.6, 0.001));

      // 3. Complete quiz -> NOW lesson is completed (100%)
      final finished = await repo.recordQuizCompleted(
        lessonId: 'les-water-cycle',
        lessonTitle: 'Water Cycle',
      );
      expect(finished.quizCompleted, isTrue);
      expect(finished.isCompleted, isTrue);
      expect(finished.progressPercentage, closeTo(1.0, 0.001));

      // Completed lesson must NOT be returned as unfinished
      expect(await repo.getLatestUnfinishedLesson('c1'), isNull);
    });

    test('persists checkpoints and handles corrupted storage gracefully',
        () async {
      final storage = InMemoryLocalStorageService();
      final repo = MockProgressRepository(storage);

      await repo.saveCheckpoint(
        ActivityCheckpoint(
          lessonId: 'les-water-cycle',
          learningMode: 'explore',
          sectionIndex: 2,
          simulationStageId: 'cooling',
          updatedAt: DateTime.utc(2026, 12, 21, 11, 0),
        ),
      );

      // Recreate repo on same storage to simulate app restart
      final reloaded = MockProgressRepository(storage);
      final cp = await reloaded.getCheckpoint('les-water-cycle');
      expect(cp?.learningMode, 'explore');
      expect(cp?.simulationStageId, 'cooling');

      // Corrupt JSON should not crash repository
      await storage.writeString('drishti_lesson_progress_v1', '{not-valid-json');
      await storage.writeString('drishti_activity_checkpoints_v1', 'broken');
      expect(await reloaded.getProgress('c1'), isEmpty);
      expect(await reloaded.getCheckpoint('les-water-cycle'), isNull);
    });
  });

  group('F7 Home Resume & Progress Dashboard UI', () {
    testWidgets('Home shows Resume Explore for unfinished Water Cycle lesson',
        (tester) async {
      final storage = InMemoryLocalStorageService();
      final controller = DrishtiController.createMock(storage: storage);
      await controller.updateProfile(
        ChildProfile(
          id: 'local-1',
          displayName: 'Kabir',
          age: 9,
          classLevel: 'Class 4',
          preferredLanguage: 'en-IN',
          createdAt: DateTime.utc(2026, 12, 21),
        ),
      );
      await controller.completeOnboarding();
      await controller.progressRepository.saveCheckpoint(
        ActivityCheckpoint(
          lessonId: 'les-water-cycle',
          learningMode: 'explore',
          sectionIndex: 1,
          simulationStageId: 'evaporation',
          updatedAt: DateTime.utc(2026, 12, 21, 11, 15),
        ),
      );

      await tester.pumpWidget(
        DrishtiApp(controller: controller, initialLocation: '/home'),
      );
      await tester.pumpAndSettle();

      expect(find.text('Resume Explore'), findsOneWidget);
      await tester.tap(find.text('Resume Explore'));
      await tester.pumpAndSettle();

      // Restores exact Explore simulation stage!
      expect(find.text('Stage 2: Evaporation'), findsOneWidget);
    });

    testWidgets('Progress Dashboard renders derived stats from saved records',
        (tester) async {
      final storage = InMemoryLocalStorageService();
      final controller = DrishtiController.createMock(storage: storage);
      await controller.progressRepository.recordModeCompleted(
        lessonId: 'les-water-cycle',
        lessonTitle: 'Water Cycle',
        learningMode: 'explore',
      );
      await controller.progressRepository.recordQuizCompleted(
        lessonId: 'les-water-cycle',
        lessonTitle: 'Water Cycle',
      );
      await controller.quizRepository.saveQuizResult(
        QuizResult(
          id: 'qr-100',
          childId: '',
          lessonId: 'les-water-cycle',
          lessonTitle: 'Water Cycle',
          score: 3,
          totalQuestions: 4,
          completedAt: DateTime.utc(2026, 12, 21, 11, 30),
        ),
      );

      await tester.pumpWidget(
        DrishtiApp(controller: controller, initialLocation: '/progress'),
      );
      await tester.pumpAndSettle();

      expect(find.text('Overview'), findsOneWidget);
      expect(find.text('Lessons Started'), findsOneWidget);
      expect(find.text('Lessons Completed'), findsOneWidget);
      expect(find.text('Progress by Subject'), findsOneWidget);
      expect(find.text('Learning Mode Usage'), findsOneWidget);
      expect(find.text('Recent Learning Activity'), findsOneWidget);
      expect(find.text('Quiz Results'), findsOneWidget);
    });
  });
}
