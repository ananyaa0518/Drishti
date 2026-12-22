import 'package:flutter/foundation.dart';

/// Centralized API configuration for the Drishti FastAPI backend (`/api/`).
///
/// Override at build/run time with:
/// `--dart-define=DRISHTI_API_BASE_URL=http://10.0.2.2:8000` (Android emulator)
/// `--dart-define=DRISHTI_API_BASE_URL=http://192.168.1.x:8000` (Physical device LAN)
abstract final class ApiConfig {
  static const String _envBaseUrl = String.fromEnvironment(
    'DRISHTI_API_BASE_URL',
    defaultValue: '',
  );

  static const Duration requestTimeout = Duration(seconds: 12);

  /// Normalized base URL without trailing slash.
  static String get baseUrl {
    if (_envBaseUrl.isNotEmpty) {
      return _envBaseUrl.replaceAll(RegExp(r'/+$'), '');
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://127.0.0.1:8000';
  }
}
