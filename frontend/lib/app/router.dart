import 'package:go_router/go_router.dart';

import '../features/home/home_screen.dart';
import '../features/learning/learning_activity_screens.dart';
import '../features/learning/learning_mode_screen.dart';
import '../features/lessons/lesson_intro_screen.dart';
import '../features/lessons/lesson_list_screen.dart';
import '../features/onboarding/accessibility_setup_screen.dart';
import '../features/onboarding/language_screen.dart';
import '../features/onboarding/setup_confirmation_screen.dart';
import '../features/onboarding/welcome_screen.dart';
import '../features/profile/profile_setup_screen.dart';
import '../features/progress/progress_screen.dart';
import '../features/quiz/quiz_screens.dart';
import '../features/settings/settings_screen.dart';
import '../features/subjects/subjects_screen.dart';
import '../features/tutor/tutor_models.dart';
import '../features/tutor/tutor_screen.dart';
import '../shared/components/components.dart';
import '../shared/widgets/accessible_page_scaffold.dart';

/// Centralized GoRouter configuration with all 18 named routes for Drishti
/// and an accessible fallback for unexpected routes.
GoRouter createAppRouter({String initialLocation = '/'}) {
  return GoRouter(
    initialLocation: initialLocation,
    errorBuilder: (context, state) => AccessiblePageScaffold(
      title: 'Page Not Found',
      body: EmptyState(
        title: 'We could not open that page',
        message: 'Let us take you back to the Drishti Home screen.',
        actionLabel: 'Return to Home',
        onAction: () => context.goNamed('home'),
      ),
    ),
    routes: [
      GoRoute(
        path: '/',
        name: 'welcome',
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: '/profile-setup',
        name: 'profileSetup',
        builder: (context, state) => const ProfileSetupScreen(),
      ),
      GoRoute(
        path: '/language',
        name: 'language',
        builder: (context, state) => const LanguageScreen(),
      ),
      GoRoute(
        path: '/accessibility',
        name: 'accessibility',
        builder: (context, state) => const AccessibilitySetupScreen(),
      ),
      GoRoute(
        path: '/setup-confirmation',
        name: 'setupConfirmation',
        builder: (context, state) => const SetupConfirmationScreen(),
      ),
      GoRoute(
        path: '/home',
        name: 'home',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/subjects',
        name: 'subjects',
        builder: (context, state) => const SubjectsScreen(),
      ),
      GoRoute(
        path: '/subjects/:subjectId/lessons',
        name: 'lessons',
        builder: (context, state) => LessonListScreen(
          subjectId: state.pathParameters['subjectId'] ?? '',
        ),
      ),
      GoRoute(
        path: '/lessons/:lessonId/intro',
        name: 'lessonIntro',
        builder: (context, state) => LessonIntroScreen(
          lessonId: state.pathParameters['lessonId'] ?? '',
        ),
      ),
      GoRoute(
        path: '/lessons/:lessonId/mode',
        name: 'learningMode',
        builder: (context, state) => LearningModeScreen(
          lessonId: state.pathParameters['lessonId'] ?? '',
        ),
      ),
      GoRoute(
        path: '/lessons/:lessonId/listen',
        name: 'listen',
        builder: (context, state) => ListenModeScreen(
          lessonId: state.pathParameters['lessonId'] ?? '',
        ),
      ),
      GoRoute(
        path: '/lessons/:lessonId/explore',
        name: 'explore',
        builder: (context, state) => ExploreModeScreen(
          lessonId: state.pathParameters['lessonId'] ?? '',
        ),
      ),
      GoRoute(
        path: '/lessons/:lessonId/read-touch',
        name: 'readTouch',
        builder: (context, state) => ReadTouchModeScreen(
          lessonId: state.pathParameters['lessonId'] ?? '',
        ),
      ),
      GoRoute(
        path: '/tutor',
        name: 'tutor',
        builder: (context, state) => TutorScreen(
          tutorContext: state.extra is TutorContext
              ? state.extra as TutorContext
              : null,
        ),
      ),
      GoRoute(
        path: '/lessons/:lessonId/quiz',
        name: 'quiz',
        builder: (context, state) => QuizScreen(
          lessonId: state.pathParameters['lessonId'] ?? '',
        ),
      ),
      GoRoute(
        path: '/lessons/:lessonId/quiz/result',
        name: 'quizResult',
        builder: (context, state) => QuizResultScreen(
          lessonId: state.pathParameters['lessonId'] ?? '',
          score: int.tryParse(state.uri.queryParameters['score'] ?? '0') ?? 0,
          total: int.tryParse(state.uri.queryParameters['total'] ?? '0') ?? 0,
          skipped:
              int.tryParse(state.uri.queryParameters['skipped'] ?? '0') ?? 0,
        ),
      ),
      GoRoute(
        path: '/progress',
        name: 'progress',
        builder: (context, state) => const ProgressScreen(),
      ),
      GoRoute(
        path: '/settings',
        name: 'settings',
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
}
