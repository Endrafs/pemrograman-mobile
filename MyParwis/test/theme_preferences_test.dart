import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myparwis/core/network/api_client.dart';
import 'package:myparwis/core/storage/token_storage.dart';
import 'package:myparwis/models/app_settings.dart';
import 'package:myparwis/services/settings_service.dart';
import 'package:myparwis/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('theme defaults to dark and uses the server accent', () async {
    SharedPreferences.setMockInitialValues({});

    final state = AppState(autoDetectServer: false);
    addTearDown(state.dispose);

    expect(state.themeMode, ThemeMode.dark);
    expect(state.accentOverrideHex, isNull);
    // Mode gelap tetap menjadi default agar tampilan lama tidak berubah.
    expect(state.resolveBrightness(Brightness.light), Brightness.dark);
    expect(state.resolveBrightness(Brightness.dark), Brightness.dark);
    expect(state.accent, AppSettings.fallback.accent);
  });

  test(
    'theme mode is saved to the device and restored on next launch',
    () async {
      SharedPreferences.setMockInitialValues({});

      final state = AppState(autoDetectServer: false);
      addTearDown(state.dispose);

      await state.setThemeMode(ThemeMode.light);
      expect(state.themeMode, ThemeMode.light);
      expect(await TokenStorage().readThemeMode(), 'light');

      final restored = AppState(
        autoDetectServer: false,
        settingsService: _HangingSettingsService(),
      );
      addTearDown(restored.dispose);

      await restored.init();

      expect(restored.themeMode, ThemeMode.light);
      expect(restored.resolveBrightness(Brightness.dark), Brightness.light);
    },
  );

  test('system theme mode follows the platform brightness', () async {
    SharedPreferences.setMockInitialValues({});

    final state = AppState(autoDetectServer: false);
    addTearDown(state.dispose);

    await state.setThemeMode(ThemeMode.system);
    expect(await TokenStorage().readThemeMode(), 'system');
    expect(state.resolveBrightness(Brightness.light), Brightness.light);
    expect(state.resolveBrightness(Brightness.dark), Brightness.dark);
  });

  test('accent override is normalized, saved and restored', () async {
    SharedPreferences.setMockInitialValues({});

    final state = AppState(autoDetectServer: false);
    addTearDown(state.dispose);

    await state.setAccentOverride('#0ea5e9');

    expect(state.accentOverrideHex, '#0EA5E9');
    expect(state.accent, const Color(0xFF0EA5E9));
    expect(await TokenStorage().readAccentOverride(), '#0EA5E9');

    final restored = AppState(
      autoDetectServer: false,
      settingsService: _HangingSettingsService(),
    );
    addTearDown(restored.dispose);

    await restored.init();

    expect(restored.accentOverrideHex, '#0EA5E9');
    expect(restored.accent, const Color(0xFF0EA5E9));
  });

  test('invalid accent is ignored and the override can be cleared', () async {
    SharedPreferences.setMockInitialValues({});

    final state = AppState(autoDetectServer: false);
    addTearDown(state.dispose);

    await state.setAccentOverride('bukan-warna');
    expect(state.accentOverrideHex, isNull);
    expect(await TokenStorage().readAccentOverride(), isNull);

    await state.setAccentOverride('#22C55E');
    expect(await TokenStorage().readAccentOverride(), '#22C55E');

    await state.setAccentOverride(null);
    expect(state.accentOverrideHex, isNull);
    expect(state.accent, AppSettings.fallback.accent);
    expect(await TokenStorage().readAccentOverride(), isNull);
  });
}

/// Settings service yang tidak pernah selesai agar `init()` tidak menembak
/// jaringan saat menguji pemulihan preferensi tampilan.
class _HangingSettingsService extends SettingsService {
  _HangingSettingsService() : super(ApiClient());

  @override
  Future<AppSettings> fetch({Duration? timeout}) {
    return Completer<AppSettings>().future;
  }
}
