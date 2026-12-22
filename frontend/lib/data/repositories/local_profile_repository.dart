import '../../core/accessibility/accessibility_settings.dart';
import '../../core/constants/app_constants.dart';
import '../../core/storage/local_storage_service.dart';
import '../models/child_profile.dart';
import 'drishti_repositories.dart';

/// Device-local profile and accessibility preferences repository.
/// Learning data is NEVER stored here — it comes exclusively from FastAPI.
class LocalProfileRepository implements ProfileRepository {
  LocalProfileRepository(this._storage);

  final LocalStorageService _storage;

  @override
  Future<ChildProfile?> getActiveProfile() async {
    final json = await _storage.readJson(AppConstants.keyChildProfile);
    if (json != null) return ChildProfile.fromJson(json);
    return null;
  }

  @override
  Future<ChildProfile> saveProfile(ChildProfile profile) async {
    await _storage.writeJson(AppConstants.keyChildProfile, profile.toJson());
    await _storage.writeString(
      AppConstants.keyLanguage,
      profile.preferredLanguage,
    );
    return profile;
  }

  @override
  Future<String> getPreferredLanguage() async {
    final saved = await _storage.readString(AppConstants.keyLanguage);
    if (saved != null && saved.isNotEmpty) return saved;
    final profile = await getActiveProfile();
    return profile?.preferredLanguage ?? AppConstants.languageEnglish;
  }

  @override
  Future<String> savePreferredLanguage(String languageCode) async {
    await _storage.writeString(AppConstants.keyLanguage, languageCode);
    final profile = await getActiveProfile();
    if (profile != null) {
      await _storage.writeJson(
        AppConstants.keyChildProfile,
        profile.copyWith(preferredLanguage: languageCode).toJson(),
      );
    }
    return languageCode;
  }

  @override
  Future<AccessibilitySettings> getAccessibilitySettings() async {
    final json = await _storage.readJson(AppConstants.keyAccessibilitySettings);
    if (json != null) return AccessibilitySettings.fromJson(json);
    return const AccessibilitySettings();
  }

  @override
  Future<AccessibilitySettings> saveAccessibilitySettings(
    AccessibilitySettings settings,
  ) async {
    await _storage.writeJson(
      AppConstants.keyAccessibilitySettings,
      settings.toJson(),
    );
    return settings;
  }

  @override
  Future<bool> isOnboardingCompleted() async {
    final raw = await _storage.readString(AppConstants.keyOnboardingCompleted);
    return raw == 'true';
  }

  @override
  Future<void> setOnboardingCompleted(bool completed) async {
    await _storage.writeString(
      AppConstants.keyOnboardingCompleted,
      completed ? 'true' : 'false',
    );
  }
}
