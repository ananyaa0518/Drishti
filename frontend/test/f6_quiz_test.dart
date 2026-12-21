import 'package:drishti/app/app.dart';
import 'package:drishti/core/constants/app_constants.dart';
import 'package:drishti/core/storage/local_storage_service.dart';
import 'package:drishti/data/mock/mock_quiz_data.dart';
import 'package:drishti/data/models/quiz_result.dart';
import 'package:drishti/data/repositories/drishti_scope.dart';
import 'package:drishti/data/repositories/mock_repositories.dart';
import 'package:drishti/features/quiz/quiz_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('QuizEngine scoring & retry/skip rules', () {
    test('correct answer earns 1 point; incorrect allows retry without revealing answer', () {
      final questions = MockQuizData.byLessonId['les-fractions']!;
      final engine = QuizEngine(
        quizId: 'quiz-fr',
        lessonId: 'les-fractions',
        questions: questions,
      );

      // Incorrect attempt
      final wrong = engine.submitAnswer('Only big numbers');
      expect(wrong.isCorrect, isFalse);
      expect(wrong.canRetry, isTrue);
      expect(wrong.feedbackMessage, isNot(contains('Equal parts of a whole')));
      expect(engine.currentStatus, QuestionStatus.incorrectAttempt);
      expect(engine.score, 0);

      // Retry and answer correctly -> still earns 1 point!
      final right = engine.submitAnswer('Equal parts of a whole');
      expect(right.isCorrect, isTrue);
      expect(right.canRetry, isFalse);
      expect(engine.currentStatus, QuestionStatus.correct);
      expect(engine.score, 1);
    });

    test('skip earns 0 points and quiz completes only when all resolved', () {
      final questions = MockQuizData.byLessonId['les-fractions']!;
      final engine = QuizEngine(
        quizId: 'quiz-fr',
        lessonId: 'les-fractions',
        questions: questions,
      );

      expect(engine.advanceToNextUnresolved(), isTrue);
      expect(engine.skipCurrentQuestion(), isTrue); // skip Q2 (0 pts)
      expect(engine.skippedCount, 1);
      expect(engine.isCompleted, isFalse);

      engine.submitAnswer('One quarter'); // Q3 correct (1 pt)
      expect(engine.advanceToNextUnresolved(), isTrue); // back to Q1

      engine.submitAnswer('Equal parts of a whole'); // Q1 correct (1 pt)
      expect(engine.advanceToNextUnresolved(), isFalse); // all resolved
      expect(engine.isCompleted, isTrue);
      expect(engine.score, 2);
      expect(engine.totalQuestions, 3);
      expect(engine.skippedCount, 1);
    });

    test('supports Hindi question content and restores from QuizAttempt', () {
      final questions = MockQuizData.byLessonId['les-water-cycle']!;
      final engine = QuizEngine(
        quizId: 'quiz-wc',
        lessonId: 'les-water-cycle',
        questions: questions,
        language: AppConstants.languageHindi,
      );

      expect(engine.currentQuestion.accessibleFor('hi-IN'), contains('सूरज'));
      final res = engine.submitAnswer('वह भाप बनकर उड़ जाता है');
      expect(res.isCorrect, isTrue);
      engine.advanceToNextUnresolved();

      final saved = engine.toAttempt();
      final restored = QuizEngine(
        quizId: 'quiz-wc',
        lessonId: 'les-water-cycle',
        questions: questions,
        language: AppConstants.languageHindi,
        restoreFrom: saved,
      );
      expect(restored.score, 1);
      expect(restored.currentIndex, 1);
    });
  });

  group('Quiz persistence & UI flow', () {
    test('retrieves all 4 lesson question sets and persists unfinished attempt',
        () async {
      final storage = InMemoryLocalStorageService();
      final repo = MockQuizRepository(storage);

      expect(await repo.getQuestionsForLesson('les-water-cycle'), hasLength(4));
      expect(await repo.getQuestionsForLesson('les-fractions'), hasLength(3));
      expect(await repo.getQuestionsForLesson('les-hindi-story'), hasLength(3));
      expect(await repo.getQuestionsForLesson('les-english-vocab'), hasLength(3));

      await repo.saveAttempt(
        const QuizAttempt(
          quizId: 'quiz-fr',
          lessonId: 'les-fractions',
          attemptNumber: 1,
          questionStates: {'q-fr-1': QuestionStatus.correct},
          currentIndex: 1,
          score: 1,
          totalQuestions: 3,
          completed: false,
        ),
      );

      final loaded = await repo.getActiveAttempt('les-fractions');
      expect(loaded, isNotNull);
      expect(loaded!.currentIndex, 1);
      expect(loaded.score, 1);
    });

    testWidgets('Quiz intro -> answer -> skip -> complete -> Result screen',
        (tester) async {
      final controller = DrishtiController.createMock();
      await tester.pumpWidget(
        DrishtiApp(
          controller: controller,
          initialLocation: '/lessons/les-fractions/quiz',
        ),
      );
      await tester.pumpAndSettle();

      // Quiz Introduction
      expect(find.text('Quiz Introduction'), findsOneWidget);
      expect(find.text('Fractions Quiz'), findsOneWidget);
      await tester.tap(find.text('Start Quiz'));
      await tester.pumpAndSettle();

      // Q1: select correct & submit
      expect(find.text('What does a fraction represent?'), findsOneWidget);
      await tester.tap(find.text('Equal parts of a whole'));
      await tester.pumpAndSettle();
      final submit1 = find.text('Submit Answer');
      await tester.ensureVisible(submit1);
      await tester.tap(submit1);
      await tester.pumpAndSettle();
      expect(find.textContaining('Great job!'), findsOneWidget);

      final next1 = find.text('Next Question');
      await tester.ensureVisible(next1);
      await tester.tap(next1);
      await tester.pumpAndSettle();

      // Q2: skip
      final skip2 = find.text('Skip Question');
      await tester.ensureVisible(skip2);
      await tester.tap(skip2);
      await tester.pumpAndSettle();

      // Q3: select correct & submit
      await tester.tap(find.text('One quarter'));
      await tester.pumpAndSettle();
      final submit3 = find.text('Submit Answer');
      await tester.ensureVisible(submit3);
      await tester.tap(submit3);
      await tester.pumpAndSettle();

      final finishBtn = find.text('Next Question');
      await tester.ensureVisible(finishBtn);
      await tester.tap(finishBtn);
      await tester.pumpAndSettle();

      // Quiz Result Screen
      expect(find.text('Final Score: 2 / 3'), findsOneWidget);
      expect(find.text('Correct Answers'), findsOneWidget);
      expect(find.text('Skipped Questions'), findsOneWidget);
      expect(find.text('Retry Quiz'), findsOneWidget);
      expect(find.text('Return to Lesson'), findsOneWidget);
    });
  });
}
