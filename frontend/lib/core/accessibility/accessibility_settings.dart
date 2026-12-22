import '../constants/app_constants.dart';

/// Supported Braille input modes aligned with the Drishti API contract.
enum BrailleInputMode {
  none('none', 'No Braille Input'),
  onScreenBraille('on_screen_braille', 'On-Screen Braille Keyboard'),
  refreshableDisplay('refreshable_display', 'Refreshable Braille Display'),
  hardwareKeyboard('hardware_keyboard', 'Hardware Braille Keyboard');

  const BrailleInputMode(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static BrailleInputMode fromApiValue(String? value) {
    return BrailleInputMode.values.firstWhere(
      (mode) => mode.apiValue == value,
      orElse: () => BrailleInputMode.none,
    );
  }
}

/// Child-level accessibility preferences persisted locally and used across
/// onboarding, learning modes, and settings.
class AccessibilitySettings {
  const AccessibilitySettings({
    this.screenReaderPreferred = true,
    this.speechFeedbackEnabled = true,
    this.speechLanguage = AppConstants.languageEnglish,
    this.brailleEnabled = false,
    this.refreshableBrailleDisplay = false,
    this.preferredBrailleInput = BrailleInputMode.none,
    this.speechSpeed = AppConstants.defaultSpeechSpeed,
    this.audioEnabled = true,
    this.highContrastEnabled = false,
    this.hapticsEnabled = true,
  });

  /// Reflects whether the child/educator prefers screen-reader-optimized layouts.
  /// TalkBack itself is controlled strictly by Android system settings.
  final bool screenReaderPreferred;
  final bool speechFeedbackEnabled;
  final String speechLanguage;
  final bool brailleEnabled;

  /// Indicates whether a compatible OS/device refreshable Braille display is used.
  final bool refreshableBrailleDisplay;
  final BrailleInputMode preferredBrailleInput;
  final double speechSpeed;
  final bool audioEnabled;
  final bool highContrastEnabled;
  final bool hapticsEnabled;

  AccessibilitySettings copyWith({
    bool? screenReaderPreferred,
    bool? speechFeedbackEnabled,
    String? speechLanguage,
    bool? brailleEnabled,
    bool? refreshableBrailleDisplay,
    BrailleInputMode? preferredBrailleInput,
    double? speechSpeed,
    bool? audioEnabled,
    bool? highContrastEnabled,
    bool? hapticsEnabled,
  }) {
    return AccessibilitySettings(
      screenReaderPreferred:
          screenReaderPreferred ?? this.screenReaderPreferred,
      speechFeedbackEnabled:
          speechFeedbackEnabled ?? this.speechFeedbackEnabled,
      speechLanguage: speechLanguage ?? this.speechLanguage,
      brailleEnabled: brailleEnabled ?? this.brailleEnabled,
      refreshableBrailleDisplay:
          refreshableBrailleDisplay ?? this.refreshableBrailleDisplay,
      preferredBrailleInput:
          preferredBrailleInput ?? this.preferredBrailleInput,
      speechSpeed: (speechSpeed ?? this.speechSpeed)
          .clamp(AppConstants.minSpeechSpeed, AppConstants.maxSpeechSpeed),
      audioEnabled: audioEnabled ?? this.audioEnabled,
      highContrastEnabled: highContrastEnabled ?? this.highContrastEnabled,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'screen_reader_preferred': screenReaderPreferred,
        'speech_feedback_enabled': speechFeedbackEnabled,
        'speech_language': speechLanguage,
        'braille_enabled': brailleEnabled,
        'refreshable_braille_display': refreshableBrailleDisplay,
        'preferred_braille_input': preferredBrailleInput.apiValue,
        'speech_speed': speechSpeed,
        'audio_enabled': audioEnabled,
        'high_contrast_enabled': highContrastEnabled,
        'haptics_enabled': hapticsEnabled,
      };

  factory AccessibilitySettings.fromJson(Map<String, dynamic> json) {
    final rawSpeed = (json['speech_speed'] as num?)?.toDouble() ??
        AppConstants.defaultSpeechSpeed;
    return AccessibilitySettings(
      screenReaderPreferred: json['screen_reader_preferred'] as bool? ?? true,
      speechFeedbackEnabled: json['speech_feedback_enabled'] as bool? ?? true,
      speechLanguage:
          json['speech_language'] as String? ?? AppConstants.languageEnglish,
      brailleEnabled: json['braille_enabled'] as bool? ?? false,
      refreshableBrailleDisplay:
          json['refreshable_braille_display'] as bool? ?? false,
      preferredBrailleInput: BrailleInputMode.fromApiValue(
        json['preferred_braille_input'] as String?,
      ),
      speechSpeed: rawSpeed.clamp(
        AppConstants.minSpeechSpeed,
        AppConstants.maxSpeechSpeed,
      ),
      audioEnabled: json['audio_enabled'] as bool? ?? true,
      highContrastEnabled: json['high_contrast_enabled'] as bool? ?? false,
      hapticsEnabled: json['haptics_enabled'] as bool? ?? true,
    );
  }
}
