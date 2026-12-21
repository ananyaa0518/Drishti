import 'package:drishti/app/app.dart';
import 'package:drishti/core/accessibility/accessibility_settings.dart';
import 'package:drishti/core/storage/local_storage_service.dart';
import 'package:drishti/core/theme/app_theme.dart';
import 'package:drishti/data/models/child_profile.dart';
import 'package:drishti/data/models/lesson.dart';
import 'package:drishti/data/models/quiz_result.dart';
import 'package:drishti/data/repositories/mock_repositories.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('App startup & navigation', () {
    testWidgets('boots on Welcome screen and navigates to Home and Subjects',
        (tester) async {
      await tester.pumpWidget(const DrishtiApp());
      await tester.pumpAndSettle();

      expect(find.text('Welcome to Drishti'), findsOneWidget);

      await tester.tap(find.text('Go to Home'));
      await tester.pumpAndSettle();
      expect(find.text('Drishti Home'), findsOneWidget);

      await tester.tap(find.text('Choose a Subject'));
      await tester.pumpAndSettle();
      expect(find.text('Mathematics'), findsOneWidget);
      expect(find.text('Science'), findsOneWidget);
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

    test('AccessibilitySettings clamps speech speed', () {
      final settings = AccessibilitySettings.fromJson({
        'braille_enabled': true,
        'preferred_braille_input': 'refreshable_display',
        'speech_speed': 3.0,
        'audio_enabled': true,
      });

      expect(settings.brailleEnabled, isTrue);
      expect(settings.preferredBrailleInput, BrailleInputMode.refreshableDisplay);
      expect(settings.speechSpeed, 1.5);
    });
  });

  group('Mock repositories', () {
    test('retrieves subjects, lessons, and persists profile locally', () async {
      final storage = InMemoryLocalStorageService();
      final profileRepo = MockProfileRepository(storage);
      final curriculumRepo = MockCurriculumRepository();

      final subjects = await curriculumRepo.getSubjects();
      expect(subjects.length, greaterThanOrEqualTo(4));

      final mathLessons = await curriculumRepo.getLessonsBySubject('sub-math');
      expect(mathLessons, isNotEmpty);

      final active = await profileRepo.getActiveProfile();
      expect(active, isNotNull);

      final updated = active!.copyWith(displayName: 'Ananya');
      await profileRepo.saveProfile(updated);
      final reloaded = await profileRepo.getActiveProfile();
      expect(reloaded?.displayName, 'Ananya');
    });
  });
}
