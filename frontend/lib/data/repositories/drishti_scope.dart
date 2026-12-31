import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../../core/accessibility/accessibility_settings.dart';
import '../../core/constants/app_constants.dart';
import '../../core/localization/app_strings.dart';
import '../../core/network/drishti_api_client.dart';
import '../../core/storage/local_storage_service.dart';
import '../../services/audio_recorder_service.dart';
import '../../services/audio_service.dart';
import '../../services/learning_audio_controller.dart';
import '../models/child_profile.dart';
import 'api_repositories.dart';
import 'drishti_repositories.dart';
import 'local_profile_repository.dart';

/// Holds app-wide FastAPI repositories and device-local profile/accessibility
/// preferences. FastAPI is the single source of truth for all learning data.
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
    required this.sessionRepository,
    required this.simulationRepository,
    required this.tutorRepository,
    required this.voiceRepository,
    required this.audioService,
    required this.audioController,
    required this.recorderService,
    required this.apiClient,
  });

  /// Connects exclusively to the FastAPI `/api/` backend while keeping child
  /// profile, language, and accessibility preferences stored locally.
  factory DrishtiController.createApi({
    LocalStorageService? storage,
    String? baseUrl,
    http.Client? httpClient,
    AudioBytePlayer? audioPlayer,
    AudioRecorderService? recorderService,
  }) {
    final localStorage = storage ?? InMemoryLocalStorageService();
    final client = DrishtiApiClient(baseUrl: baseUrl, httpClient: httpClient);
    final voiceRepo = ApiVoiceRepository(client);
    final audioService = AudioService(voiceRepo, player: audioPlayer);
    return DrishtiController(
      storage: localStorage,
      profileRepository: LocalProfileRepository(localStorage),
      curriculumRepository: ApiCurriculumRepository(client),
      quizRepository: ApiQuizRepository(client),
      progressRepository: ApiProgressRepository(client),
      sessionRepository: ApiSessionRepository(client),
      simulationRepository: ApiSimulationRepository(client),
      tutorRepository: ApiTutorRepository(client),
      voiceRepository: voiceRepo,
      audioService: audioService,
      audioController: LearningAudioController(audioService),
      recorderService: recorderService ?? PlatformAudioRecorderService(),
      apiClient: client,
    );
  }

  final LocalStorageService storage;
  final ProfileRepository profileRepository;
  final CurriculumRepository curriculumRepository;
  final ApiQuizRepository quizRepository;
  final ProgressRepository progressRepository;
  final ApiSessionRepository sessionRepository;
  final ApiSimulationRepository simulationRepository;
  final ApiTutorRepository tutorRepository;
  final ApiVoiceRepository voiceRepository;
  final AudioService audioService;
  final LearningAudioController audioController;
  final AudioRecorderService recorderService;
  final DrishtiApiClient apiClient;

  ChildProfile? _activeProfile;
  AccessibilitySettings _accessibility = const AccessibilitySettings();
  String _preferredLanguage = AppConstants.languageEnglish;
  bool _onboardingCompleted = false;
  bool _initialized = false;
  final Map<String, String> _sessionIdsByLesson = {};

  ChildProfile? get activeProfile => _activeProfile;
  AccessibilitySettings get accessibility => _accessibility;
  String get preferredLanguage => _preferredLanguage;
  AppStrings get strings => AppStrings(_preferredLanguage);
  bool get onboardingCompleted => _onboardingCompleted;
  bool get isReturningUser => _onboardingCompleted && _activeProfile != null;
  bool get initialized => _initialized;

  String? sessionIdForLesson(String lessonId) => _sessionIdsByLesson[lessonId];

  /// Returns an existing backend session ID for [lessonId], or creates one via
  /// `POST /api/sessions`.
  Future<String> ensureSession({
    required String lessonId,
    String learningMode = 'listen',
  }) async {
    final existing = _sessionIdsByLesson[lessonId];
    if (existing != null && existing.isNotEmpty) return existing;

    final session = await sessionRepository.createSession(
      lessonId: lessonId,
      learningMode: learningMode,
      language: _preferredLanguage,
    );
    final id = session['id'] as String?;
    if (id == null || id.isEmpty) {
      throw const ApiException(
        message: 'Backend did not return a valid session ID.',
        code: 'INVALID_SESSION',
      );
    }
    _sessionIdsByLesson[lessonId] = id;
    return id;
  }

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

  @override
  void dispose() {
    audioController.dispose();
    audioService.dispose();
    apiClient.close();
    super.dispose();
  }
}
