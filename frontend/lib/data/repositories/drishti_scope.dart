import 'package:material_ui/material_ui.dart';

import '../../core/accessibility/accessibility_settings.dart';
import '../../core/storage/local_storage_service.dart';
import '../../services/audio_service.dart';
import '../../services/speech_service.dart';
import '../models/child_profile.dart';
import 'drishti_repositories.dart';
import 'mock_repositories.dart';

/// Holds app-wide repositories, services, and mutable UI state (accessibility
/// theme & active child profile) for Phase 2 without backend dependencies.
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

  factory DrishtiController.createMock() {
    final storage = InMemoryLocalStorageService();
    return DrishtiController(
      storage: storage,
      profileRepository: MockProfileRepository(storage),
      curriculumRepository: MockCurriculumRepository(),
      quizRepository: MockQuizRepository(),
      progressRepository: MockProgressRepository(),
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
  bool _initialized = false;

  ChildProfile? get activeProfile => _activeProfile;
  AccessibilitySettings get accessibility => _accessibility;
  bool get initialized => _initialized;

  Future<void> initialize() async {
    _activeProfile = await profileRepository.getActiveProfile();
    _accessibility = await profileRepository.getAccessibilitySettings();
    _initialized = true;
    notifyListeners();
  }

  Future<void> updateProfile(ChildProfile profile) async {
    _activeProfile = await profileRepository.saveProfile(profile);
    notifyListeners();
  }

  Future<void> updateAccessibility(AccessibilitySettings settings) async {
    _accessibility =
        await profileRepository.saveAccessibilitySettings(settings);
    notifyListeners();
  }
}
