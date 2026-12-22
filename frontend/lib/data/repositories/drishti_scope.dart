import 'package:material_ui/material_ui.dart';

import '../../core/accessibility/accessibility_settings.dart';
import '../../core/constants/app_constants.dart';
import '../../core/localization/app_strings.dart';
import '../../core/storage/local_storage_service.dart';
import '../../services/audio_service.dart';
import '../../services/speech_service.dart';
import '../models/child_profile.dart';
import 'drishti_repositories.dart';
import 'mock_repositories.dart';

/// Holds app-wide repositories, services, and mutable UI state (accessibility
/// theme, active child profile, language & onboarding completion) for Phase 2.
class DrishtiScope extends InheritedNotifier<DrishtiController> {
  const DrishtiScope({
    super.key,
    required DrishtiController controller,
    required super.child,
  }) : super(notifier: controller);

  static DrishtiController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<DrishtiScope>();
    assert(scope != null, 'DrishtiScope not found in widget tree');
    return scope!.notifier!;
  }
}

class DrishtiController extends ChangeNotifier {
  DrishtiController({
    required this.storage,
    required this.profileRepository,
    required this.curriculumRepository,
    required this.quizRepository,
    required this.progressRepository,
    required this.audioService,
    required this.speechService,
  });

  factory DrishtiController.createMock({LocalStorageService? storage}) {
    final localStorage = storage ?? InMemoryLocalStorageService();
    return DrishtiController(
      storage: localStorage,
      profileRepository: MockProfileRepository(localStorage),
      curriculumRepository: MockCurriculumRepository(),
      quizRepository: MockQuizRepository(localStorage),
      progressRepository: MockProgressRepository(localStorage),
      audioService: MockAudioService(),
      speechService: MockSpeechService(),
    );
  }

  final LocalStorageService storage;
  final ProfileRepository profileRepository;
  final CurriculumRepository curriculumRepository;
  final QuizRepository quizRepository;
  final ProgressRepository progressRepository;
  final AudioService audioService;
  final SpeechService speechService;

  ChildProfile? _activeProfile;
  AccessibilitySettings _accessibility = const AccessibilitySettings();
  String _preferredLanguage = AppConstants.languageEnglish;
  bool _onboardingCompleted = false;
  bool _initialized = false;

  ChildProfile? get activeProfile => _activeProfile;
  AccessibilitySettings get accessibility => _accessibility;
  String get preferredLanguage => _preferredLanguage;
  AppStrings get strings => AppStrings(_preferredLanguage);
  bool get onboardingCompleted => _onboardingCompleted;
  bool get isReturningUser => _onboardingCompleted && _activeProfile != null;
  bool get initialized => _initialized;

  Future<void> initialize() async {
    _activeProfile = await profileRepository.getActiveProfile();
    _preferredLanguage = await profileRepository.getPreferredLanguage();
    _accessibility = await profileRepository.getAccessibilitySettings();
    _onboardingCompleted = await profileRepository.isOnboardingCompleted();
    _initialized = true;
    notifyListeners();
  }

  Future<void> updateProfile(ChildProfile profile) async {
    _activeProfile = await profileRepository.saveProfile(profile);
    _preferredLanguage = profile.preferredLanguage;
    notifyListeners();
  }

  Future<void> updateLanguage(String languageCode) async {
    _preferredLanguage =
        await profileRepository.savePreferredLanguage(languageCode);
    if (_activeProfile != null) {
      _activeProfile = _activeProfile!.copyWith(
        preferredLanguage: _preferredLanguage,
      );
    }
    notifyListeners();
  }

  Future<void> updateAccessibility(AccessibilitySettings settings) async {
    _accessibility =
        await profileRepository.saveAccessibilitySettings(settings);
    notifyListeners();
  }

  Future<void> completeOnboarding() async {
    await profileRepository.setOnboardingCompleted(true);
    _onboardingCompleted = true;
    notifyListeners();
  }
}
