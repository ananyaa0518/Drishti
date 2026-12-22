import '../constants/app_constants.dart';

/// Lightweight bilingual string helper supporting English (en-IN) and Hindi (hi-IN).
class AppStrings {
  const AppStrings(this.languageCode);

  final String languageCode;

  bool get isHindi => languageCode == AppConstants.languageHindi;

  String get languageDisplayName =>
      isHindi ? 'Hindi (हिन्दी)' : 'English (India)';

  String get welcomeTitle =>
      isHindi ? 'दृष्टि में आपका स्वागत है' : 'Welcome to Drishti';

  String get welcomeDescription => isHindi
      ? '6 से 10 वर्ष के बच्चों के लिए आवाज-आधारित, सुलभ और मजेदार सीखने का साथी।'
      : 'A friendly voice-first learning companion designed for children aged 6 to 10.';

  String get welcomeSpokenIntro => isHindi
      ? 'नमस्ते! दृष्टि में आपका स्वागत है। आइए आवाज, कहानी और स्पर्श के साथ सीखें।'
      : 'Hello! Welcome to Drishti. Let us learn together through stories, voice, and touch.';

  String get startLearning => isHindi ? 'सीखना शुरू करें' : 'Start Learning';
  String get profileSetupTitle =>
      isHindi ? 'बच्चे की प्रोफ़ाइल' : 'Child Profile Setup';
  String get profileSetupSubtitle => isHindi
      ? 'माता-पिता या शिक्षक की मदद से स्थानीय डेमो प्रोफ़ाइल बनाएं। कोई लॉगिन आवश्यक नहीं है।'
      : 'Parent or educator assisted local setup. No login or personal contact info is required.';
  String get nicknameLabel => isHindi ? 'बच्चे का उपनाम' : 'Child Nickname';
  String get ageLabel => isHindi ? 'आयु' : 'Age';
  String get classLabel => isHindi ? 'कक्षा' : 'Class / Grade';
  String get saveAndContinue =>
      isHindi ? 'सहेजें और आगे बढ़ें' : 'Save & Continue';
  String get languageTitle => isHindi ? 'भाषा चुनें' : 'Language Selection';
  String get languageSubtitle => isHindi
      ? 'सीखने के लिए अपनी पसंदीदा भाषा चुनें।'
      : 'Choose your preferred language for Drishti.';
  String get accessibilityTitle =>
      isHindi ? 'सुगम्यता सेटअप' : 'Accessibility Setup';
  String get setupConfirmationTitle =>
      isHindi ? 'सेटअप की पुष्टि' : 'Setup Confirmation';
  String get continueToDrishti =>
      isHindi ? 'दृष्टि पर आगे बढ़ें' : 'Continue to Drishti';
  String get homeTitle => isHindi ? 'दृष्टि होम' : 'Drishti Home';
  String greeting(String name) => isHindi ? 'नमस्ते, $name!' : 'Hello, $name!';
  String get settingsTitle =>
      isHindi ? 'सेटिंग्स और सुगम्यता' : 'Settings & Accessibility';
}
