import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurly_saloon/app.dart';
import 'package:kurly_saloon/core/config/app_config.dart';
import 'package:kurly_saloon/core/config/app_flavor.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _flavorChannel = MethodChannel('com.kurlysaloon/flavor');

Future<AppFlavor> resolveAppFlavor({AppFlavor? explicitFlavor}) async {
  if (explicitFlavor != null) return explicitFlavor;

  const envFlavor = String.fromEnvironment('APP_FLAVOR');
  final parsedEnv = AppFlavor.tryParse(envFlavor);
  if (parsedEnv != null) return parsedEnv;

  try {
    final nativeFlavor = await _flavorChannel
        .invokeMethod<String>('getFlavor')
        .timeout(const Duration(milliseconds: 250));
    final parsedNative = AppFlavor.tryParse(nativeFlavor);
    if (parsedNative != null) return parsedNative;
  } catch (_) {
    // Fallback cleanly in tests or non-Android hosts
  }

  return AppFlavor.customer;
}

Future<void> bootstrapAndRunApp({AppFlavor? explicitFlavor}) async {
  WidgetsFlutterBinding.ensureInitialized();
  final results = await Future.wait([
    SharedPreferences.getInstance(),
    resolveAppFlavor(explicitFlavor: explicitFlavor),
  ]);

  final prefs = results[0] as SharedPreferences;
  final flavor = results[1] as AppFlavor;

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        appFlavorProvider.overrideWithValue(flavor),
      ],
      child: const KurlySaloonApp(),
    ),
  );
}
