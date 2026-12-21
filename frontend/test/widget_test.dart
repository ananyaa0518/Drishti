import 'package:drishti/app/app.dart';
import 'package:drishti/core/accessibility/accessibility_settings.dart';
import 'package:drishti/core/storage/local_storage_service.dart';
import 'package:drishti/core/theme/app_theme.dart';
import 'package:drishti/data/models/child_profile.dart';
import 'package:drishti/data/models/lesson.dart';
import 'package:drishti/data/models/quiz_result.dart';
import 'package:drishti/data/repositories/drishti_scope.dart';
import 'package:drishti/data/repositories/mock_repositories.dart';
import 'package:drishti/shared/components/components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('F2 Onboarding & returning user flow', () {
    testWidgets(
      'first-time user completes Welcome -> Profile -> Language -> Accessibility -> Confirmation -> Home',
      (tester) async {
        final storage = InMemoryLocalStorageService();
        final controller = DrishtiController.createMock(storage: storage);

        await tester.pumpWidget(DrishtiApp(controller: controller));
        await tester.pumpAndSettle();

        expect(find.text('Welcome to Drishti'), findsOneWidget);
        await tester.tap(find.text('Start Learning'));
        await tester.pumpAndSettle();

        expect(find.text('Child Profile Setup'), findsOneWidget);
        await tester.tap(find.text('Save & Continue'));
        await tester.pumpAndSettle();
        expect(find.text('Please enter a child nickname.'), findsOneWidget);

        await tester.enterText(find.byType(TextFormField), 'Ananya');
        await tester.tap(find.text('Save & Continue'));
        await tester.pumpAndSettle();

        expect(find.text('Language Selection'), findsOneWidget);
        await tester.tap(find.text('English (India)'));
        await tester.pumpAndSettle();

        expect(find.text('Accessibility Setup'), findsOneWidget);
        final reviewButton = find.text('Review Setup');
        await tester.ensureVisible(reviewButton);
        await tester.tap(reviewButton);
        await tester.pumpAndSettle();

        expect(find.text('All set, Ananya!'), findsOneWidget);
        final continueButton = find.text('Continue to Drishti');
        await tester.ensureVisible(continueButton);
        await tester.tap(continueButton);
        await tester.pumpAndSettle();

        expect(find.text('Hello, Ananya!'), findsOneWidget);
        expect(controller.onboardingCompleted, isTrue);

        final reopenedController = DrishtiController.createMock(storage: storage);
        await tester.pumpWidget(
          DrishtiApp(key: UniqueKey(), controller: reopenedController),
        );
        await tester.pumpAndSettle();

        expect(find.text('Hello, Ananya!'), findsOneWidget);
      },
    );

    testWidgets('selecting Hindi updates onboarding labels', (tester) async {
      final storage = InMemoryLocalStorageService();
      final controller = DrishtiController.createMock(storage: storage);
      await tester.pumpWidget(
        DrishtiApp(controller: controller, initialLocation: '/language'),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Hindi (हिन्दी)'));
      await tester.pumpAndSettle();

      expect(find.text('सुगम्यता सेटअप'), findsOneWidget);
    });
  });

  group('F3 Home, Subjects, Lessons & Lesson Introduction', () {
    test('subject and lesson retrieval respects displayOrder', () async {
      final repo = MockCurriculumRepository();
      final subjects = await repo.getSubjects();
      expect(subjects.map((s) => s.name).toList(), [
        'Science',
        'Mathematics',
        'Hindi',
        'English',
      ]);

      final scienceLessons = await repo.getLessonsBySubject('sub-science');
      expect(scienceLessons, hasLength(1));
      expect(scienceLessons.first.title, 'Water Cycle');
      expect(scienceLessons.first.learningObjectives, isNotEmpty);

      final mathLessons = await repo.getLessonsBySubject('sub-math');
      expect(mathLessons.first.title, 'Fractions');

      final hindiLessons = await repo.getLessonsBySubject('sub-hindi');
      expect(hindiLessons.first.title, 'Story Comprehension');

      final englishLessons = await repo.getLessonsBySubject('sub-english');
      expect(englishLessons.first.title, 'Vocabulary and Sentences');
    });

    testWidgets(
      'Home shows first-time state, then navigates Science -> Water Cycle -> Intro -> Learning Mode',
      (tester) async {
        final storage = InMemoryLocalStorageService();
        final controller = DrishtiController.createMock(storage: storage);
        await controller.updateProfile(
          ChildProfile(
            id: 'local-1',
            displayName: 'Riya',
            age: 8,
            classLevel: 'Class 3',
            preferredLanguage: 'en-IN',
            createdAt: DateTime.utc(2026, 12, 21),
          ),
        );
        await controller.completeOnboarding();

        await tester.pumpWidget(
          DrishtiApp(controller: controller, initialLocation: '/home'),
        );
        await tester.pumpAndSettle();

        // Personalized greeting & first-time Continue Learning state
        expect(find.text('Hello, Riya!'), findsOneWidget);
        expect(find.text('Start Your First Lesson!'), findsOneWidget);

        // Select Science subject card
        final scienceCard = find.text('Science');
        await tester.ensureVisible(scienceCard);
        await tester.tap(scienceCard);
        await tester.pumpAndSettle();

        // Lesson list for Science
        expect(find.text('Choose a Lesson'), findsOneWidget);
        expect(find.text('Water Cycle'), findsOneWidget);

        await tester.tap(find.text('Water Cycle'));
        await tester.pumpAndSettle();

        // Lesson Introduction
        expect(find.text('Lesson Introduction'), findsOneWidget);
        expect(find.text('What You Will Learn'), findsOneWidget);
        expect(find.text('Optional Tactile Preparation'), findsOneWidget);

        final startLesson = find.text('Start Lesson');
        await tester.ensureVisible(startLesson);
        await tester.tap(startLesson);
        await tester.pumpAndSettle();

        // Learning Mode Selection
        expect(find.text('Choose Learning Mode'), findsOneWidget);
      },
    );

    testWidgets('empty lesson list renders EmptyState for unknown subject',
        (tester) async {
      final controller = DrishtiController.createMock();
      await tester.pumpWidget(
        DrishtiApp(
          controller: controller,
          initialLocation: '/subjects/unknown-sub/lessons',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No Lessons Found'), findsOneWidget);
      expect(find.text('Back to Subjects'), findsOneWidget);
    });

    testWidgets('LoadingState and EmptyState render accessible text',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: Column(
              children: [
                LoadingState(message: 'Loading lessons...'),
                EmptyState(
                  title: 'Nothing Here',
                  message: 'Check back later.',
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Loading lessons...'), findsOneWidget);
      expect(find.text('Nothing Here'), findsOneWidget);
    });
  });

  group('Theme initialization & serialization', () {
    test('light and high-contrast dark themes initialize cleanly', () {
      expect(AppTheme.light().colorScheme.brightness, Brightness.light);
      expect(
        AppTheme.highContrastDark().colorScheme.brightness,
        Brightness.dark,
      );
    });

    test('ChildProfile, Lesson, QuizResult, AccessibilitySettings serialize', () {
      final profile = ChildProfile(
        id: 'c-1',
        displayName: 'Meera',
        age: 7,
        classLevel: 'Class 2',
        preferredLanguage: 'hi-IN',
        createdAt: DateTime.utc(2026, 12, 20, 10, 0),
      );
      expect(ChildProfile.fromJson(profile.toJson()).displayName, 'Meera');

      const lesson = Lesson(
        id: 'l-1',
        subjectId: 'sub-science',
        title: 'Water Cycle',
        description: 'Rain journey',
        classLevel: 'Class 3',
        language: 'en-IN',
        estimatedMinutes: 10,
        spokenText: 'Spoken version',
        accessibleText: 'Accessible version',
        learningObjectives: ['Objective 1'],
        displayOrder: 2,
      );
      final restoredLesson = Lesson.fromJson(lesson.toJson());
      expect(restoredLesson.spokenText, 'Spoken version');
      expect(restoredLesson.accessibleText, 'Accessible version');
      expect(restoredLesson.learningObjectives, ['Objective 1']);
      expect(restoredLesson.displayOrder, 2);

      final result = QuizResult(
        id: 'q-1',
        childId: 'c-1',
        lessonId: 'l-1',
        lessonTitle: 'Water Cycle',
        score: 2,
        totalQuestions: 4,
        completedAt: DateTime.utc(2026, 12, 20, 12, 0),
      );
      expect(QuizResult.fromJson(result.toJson()).accuracy, 0.5);

      final settings = AccessibilitySettings.fromJson({
        'screen_reader_preferred': true,
        'speech_feedback_enabled': true,
        'speech_language': 'hi-IN',
        'braille_enabled': true,
        'refreshable_braille_display': true,
        'preferred_braille_input': 'refreshable_display',
        'speech_speed': 3.0,
        'audio_enabled': true,
      });
      expect(settings.speechSpeed, 1.5);
      expect(settings.refreshableBrailleDisplay, isTrue);
    });
  });
}
