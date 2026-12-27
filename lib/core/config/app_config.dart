import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppConfigState {
  const AppConfigState({
    required this.baseUrl,
    this.isDarkMode = false,
    this.hasSeenOnboarding = false,
  });

  final String baseUrl;
  final bool isDarkMode;
  final bool hasSeenOnboarding;

  AppConfigState copyWith({
    String? baseUrl,
    bool? isDarkMode,
    bool? hasSeenOnboarding,
  }) {
    return AppConfigState(
      baseUrl: baseUrl ?? this.baseUrl,
      isDarkMode: isDarkMode ?? this.isDarkMode,
      hasSeenOnboarding: hasSeenOnboarding ?? this.hasSeenOnboarding,
    );
  }
}

class AppConfigPresets {
  static const String androidEmulator = 'http://10.0.2.2:8080';
  static const String localhostAdb = 'http://127.0.0.1:8080';
  static const String webLocalhost = 'http://localhost:8080';
  static String get defaultBaseUrl => kIsWeb ? webLocalhost : androidEmulator;
}

class AppConfigNotifier extends StateNotifier<AppConfigState> {
  AppConfigNotifier(this._prefs)
      : super(
          AppConfigState(
            baseUrl: _normalizeUrl(
              _prefs.getString(_keyBaseUrl) ?? AppConfigPresets.defaultBaseUrl,
            ),
            isDarkMode: _prefs.getBool(_keyDarkMode) ?? false,
            hasSeenOnboarding: _prefs.getBool(_keyOnboarding) ?? false,
          ),
        );

  static const _keyBaseUrl = 'kurly_base_url';
  static const _keyDarkMode = 'kurly_dark_mode';
  static const _keyOnboarding = 'kurly_seen_onboarding';

  final SharedPreferences _prefs;

  static String _normalizeUrl(String raw) {
    var trimmed = raw.trim();
    if (trimmed.isEmpty) return AppConfigPresets.defaultBaseUrl;
    if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
      trimmed = 'http://$trimmed';
    }
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  Future<void> setBaseUrl(String url) async {
    final normalized = _normalizeUrl(url);
    await _prefs.setString(_keyBaseUrl, normalized);
    state = state.copyWith(baseUrl: normalized);
  }

  Future<void> toggleDarkMode([bool? value]) async {
    final next = value ?? !state.isDarkMode;
    await _prefs.setBool(_keyDarkMode, next);
    state = state.copyWith(isDarkMode: next);
  }

  Future<void> markOnboardingSeen() async {
    await _prefs.setBool(_keyOnboarding, true);
    state = state.copyWith(hasSeenOnboarding: true);
  }
}

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('SharedPreferences must be overridden at startup');
});

final appConfigProvider =
    StateNotifierProvider<AppConfigNotifier, AppConfigState>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return AppConfigNotifier(prefs);
});
