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

/// Child-level accessibility preferences used throughout the UI.
class AccessibilitySettings {
  const AccessibilitySettings({
    this.brailleEnabled = false,
    this.preferredBrailleInput = BrailleInputMode.none,
    this.speechSpeed = AppConstants.defaultSpeechSpeed,
    this.audioEnabled = true,
    this.highContrastEnabled = false,
    this.hapticsEnabled = true,
  });

  final bool brailleEnabled;
  final BrailleInputMode preferredBrailleInput;
  final double speechSpeed;
  final bool audioEnabled;
  final bool highContrastEnabled;
  final bool hapticsEnabled;

  AccessibilitySettings copyWith({
    bool? brailleEnabled,
    BrailleInputMode? preferredBrailleInput,
    double? speechSpeed,
    bool? audioEnabled,
    bool? highContrastEnabled,
    bool? hapticsEnabled,
  }) {
    return AccessibilitySettings(
      brailleEnabled: brailleEnabled ?? this.brailleEnabled,
      preferredBrailleInput: preferredBrailleInput ?? this.preferredBrailleInput,
      speechSpeed: (speechSpeed ?? this.speechSpeed)
          .clamp(AppConstants.minSpeechSpeed, AppConstants.maxSpeechSpeed),
      audioEnabled: audioEnabled ?? this.audioEnabled,
      highContrastEnabled: highContrastEnabled ?? this.highContrastEnabled,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'braille_enabled': brailleEnabled,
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
      brailleEnabled: json['braille_enabled'] as bool? ?? false,
      preferredBrailleInput:
          BrailleInputMode.fromApiValue(json['preferred_braille_input'] as String?),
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
