import 'package:drishti/app/app.dart';
import 'package:drishti/core/accessibility/accessibility_settings.dart';
import 'package:drishti/core/storage/local_storage_service.dart';
import 'package:drishti/core/theme/app_theme.dart';
import 'package:drishti/data/models/child_profile.dart';
import 'package:drishti/data/models/lesson.dart';
import 'package:drishti/data/models/quiz_result.dart';
import 'package:drishti/data/repositories/drishti_scope.dart';
import 'package:drishti/data/repositories/mock_repositories.dart';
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

        // Screen 1: Welcome
        expect(find.text('Welcome to Drishti'), findsOneWidget);
        await tester.tap(find.text('Start Learning'));
        await tester.pumpAndSettle();

        // Screen 2: Local profile setup + validation
        expect(find.text('Child Profile Setup'), findsOneWidget);
        await tester.tap(find.text('Save & Continue'));
        await tester.pumpAndSettle();
        expect(find.text('Please enter a child nickname.'), findsOneWidget);

        await tester.enterText(find.byType(TextFormField), 'Ananya');
        await tester.tap(find.text('Save & Continue'));
        await tester.pumpAndSettle();

        // Screen 3: Language selection
        expect(find.text('Language Selection'), findsOneWidget);
        await tester.tap(find.text('English (India)'));
        await tester.pumpAndSettle();

        // Screen 4: Accessibility setup
        expect(find.text('Accessibility Setup'), findsOneWidget);
        final reviewButton = find.text('Review Setup');
        await tester.ensureVisible(reviewButton);
        await tester.tap(reviewButton);
        await tester.pumpAndSettle();

        // Screen 5: Setup confirmation
        expect(find.text('All set, Ananya!'), findsOneWidget);
        final continueButton = find.text('Continue to Drishti');
        await tester.ensureVisible(continueButton);
        await tester.tap(continueButton);
        await tester.pumpAndSettle();

        // Home screen reached
        expect(find.text('Hello, Ananya!'), findsOneWidget);
        expect(controller.onboardingCompleted, isTrue);

        // Simulate reopening the app with the same persisted storage
        final reopenedController = DrishtiController.createMock(storage: storage);
        await tester.pumpWidget(
          DrishtiApp(key: UniqueKey(), controller: reopenedController),
        );
        await tester.pumpAndSettle();

        // Returning user lands directly on Home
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

  group('Theme initialization', () {
    test('light and high-contrast dark themes initialize cleanly', () {
      final light = AppTheme.light();
      final dark = AppTheme.highContrastDark();

      expect(light.colorScheme.brightness, Brightness.light);
      expect(dark.colorScheme.brightness, Brightness.dark);
    });
  });

  group('Model serialization', () {
    test('ChildProfile round-trips JSON', () {
      final profile = ChildProfile(
        id: 'c-1',
        displayName: 'Meera',
        age: 7,
        classLevel: 'Class 2',
        preferredLanguage: 'hi-IN',
        createdAt: DateTime.utc(2026, 12, 20, 10, 0),
      );

      final restored = ChildProfile.fromJson(profile.toJson());
      expect(restored.id, profile.id);
      expect(restored.displayName, 'Meera');
      expect(restored.age, 7);
      expect(restored.preferredLanguage, 'hi-IN');
    });

    test('Lesson keeps spoken and accessible text separate', () {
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
      );

      final restored = Lesson.fromJson(lesson.toJson());
      expect(restored.spokenText, 'Spoken version');
      expect(restored.accessibleText, 'Accessible version');
    });

    test('QuizResult computes accuracy safely and round-trips JSON', () {
      final result = QuizResult(
        id: 'q-1',
        childId: 'c-1',
        lessonId: 'l-1',
        lessonTitle: 'Water Cycle',
        score: 2,
        totalQuestions: 4,
        completedAt: DateTime.utc(2026, 12, 20, 12, 0),
      );

      final restored = QuizResult.fromJson(result.toJson());
      expect(restored.accuracy, 0.5);
    });

    test('AccessibilitySettings persists all F2 flags and clamps speed', () {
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

      expect(settings.screenReaderPreferred, isTrue);
      expect(settings.speechFeedbackEnabled, isTrue);
      expect(settings.speechLanguage, 'hi-IN');
      expect(settings.brailleEnabled, isTrue);
      expect(settings.refreshableBrailleDisplay, isTrue);
      expect(settings.preferredBrailleInput, BrailleInputMode.refreshableDisplay);
      expect(settings.speechSpeed, 1.5);
    });
  });

  group('Mock repositories', () {
    test('returns null before setup and persists profile & onboarding flag',
        () async {
      final storage = InMemoryLocalStorageService();
      final profileRepo = MockProfileRepository(storage);
      final curriculumRepo = MockCurriculumRepository();

      expect(await profileRepo.getActiveProfile(), isNull);
      expect(await profileRepo.isOnboardingCompleted(), isFalse);

      final subjects = await curriculumRepo.getSubjects();
      expect(subjects.length, greaterThanOrEqualTo(4));

      final mathLessons = await curriculumRepo.getLessonsBySubject('sub-math');
      expect(mathLessons, isNotEmpty);

      final created = ChildProfile(
        id: 'local-1',
        displayName: 'Ananya',
        age: 8,
        classLevel: 'Class 3',
        preferredLanguage: 'hi-IN',
        createdAt: DateTime.utc(2026, 12, 21),
      );
      await profileRepo.saveProfile(created);
      await profileRepo.setOnboardingCompleted(true);

      expect((await profileRepo.getActiveProfile())?.displayName, 'Ananya');
      expect(await profileRepo.getPreferredLanguage(), 'hi-IN');
      expect(await profileRepo.isOnboardingCompleted(), isTrue);
    });
  });
}
