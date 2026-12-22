/// Application-wide constants for layout, spacing, touch targets,
/// and supported languages in Drishti.
abstract final class AppConstants {
  static const String appName = 'Drishti';
  static const String appTagline = 'Voice-First Learning for Every Child';

  // Touch target minimums (exceeding WCAG 48dp / Material 48dp for children)
  static const double minTouchTarget = 56.0;
  static const double largeTouchTarget = 72.0;

  // Spacing scale
  static const double spaceXs = 6.0;
  static const double spaceSm = 12.0;
  static const double spaceMd = 16.0;
  static const double spaceLg = 24.0;
  static const double spaceXl = 32.0;

  // Corner radii
  static const double radiusSm = 8.0;
  static const double radiusMd = 14.0;
  static const double radiusLg = 20.0;

  // Content layout
  static const double maxContentWidth = 720.0;

  // Speech speed bounds
  static const double minSpeechSpeed = 0.5;
  static const double maxSpeechSpeed = 1.5;
  static const double defaultSpeechSpeed = 1.0;

  // Supported BCP-47 language codes (extensible)
  static const String languageEnglish = 'en-IN';
  static const String languageHindi = 'hi-IN';

  // Local storage keys
  static const String keyChildProfile = 'drishti_child_profile';
  static const String keyAccessibilitySettings = 'drishti_accessibility_settings';
  static const String keyLanguage = 'drishti_language';
  static const String keyOnboardingCompleted = 'drishti_onboarding_completed';
  static const String keyCompletedLessons = 'drishti_completed_lessons';
  static const String keyQuizResults = 'drishti_quiz_results';
}
