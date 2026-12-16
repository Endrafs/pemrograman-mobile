import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Penyimpanan token login dan preferensi perangkat.
///
/// Token akses adalah kunci akun, jadi disimpan terenkripsi memakai
/// `flutter_secure_storage` (Keystore di Android, Keychain di iOS) sesuai
/// praktikum pertemuan 10 — bukan teks biasa di `SharedPreferences`.
///
/// Bila plugin tidak tersedia (unit test, atau desktop tanpa layanan rahasia),
/// penyimpanan otomatis jatuh kembali ke `SharedPreferences` supaya aplikasi
/// tetap berjalan dan data lama tetap terbaca.
class TokenStorage {
  TokenStorage({FlutterSecureStorage? secureStorage})
    : _secure = secureStorage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _secure;

  static const _tokenKey = 'myparwis_auth_token';
  static const _apiBaseUrlKey = 'myparwis_api_base_url';
  static const _themeModeKey = 'myparwis_theme_mode';
  static const _accentOverrideKey = 'myparwis_accent_override';

  Future<String?> readToken() async {
    final secure = await _readSecure();
    if (secure != null) {
      return secure;
    }

    // Migrasi dari versi lama yang masih menyimpan token di prefs.
    final prefs = await SharedPreferences.getInstance();
    final legacy = prefs.getString(_tokenKey);
    if (legacy == null || legacy.isEmpty) {
      return null;
    }
    if (await _writeSecure(legacy)) {
      await prefs.remove(_tokenKey);
    }
    return legacy;
  }

  Future<void> saveToken(String token) async {
    final storedSecurely = await _writeSecure(token);
    final prefs = await SharedPreferences.getInstance();
    if (storedSecurely) {
      await prefs.remove(_tokenKey);
    } else {
      await prefs.setString(_tokenKey, token);
    }
  }

  Future<String?> readApiBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_apiBaseUrlKey);
    if (value == null || value.isEmpty) {
      return null;
    }
    return value;
  }

  Future<void> saveApiBaseUrl(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_apiBaseUrlKey, value);
  }

  /// Pilihan tema disimpan di perangkat, bukan di server, supaya setiap
  /// pengguna bisa memakai mode terang/gelap sesuai selera.
  Future<String?> readThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_themeModeKey);
    if (value == null || value.isEmpty) {
      return null;
    }
    return value;
  }

  Future<void> saveThemeMode(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeModeKey, value);
  }

  Future<String?> readAccentOverride() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_accentOverrideKey);
    if (value == null || value.isEmpty) {
      return null;
    }
    return value;
  }

  Future<void> saveAccentOverride(String? value) async {
    final prefs = await SharedPreferences.getInstance();
    if (value == null || value.isEmpty) {
      await prefs.remove(_accentOverrideKey);
    } else {
      await prefs.setString(_accentOverrideKey, value);
    }
  }

  Future<void> clear() async {
    try {
      await _secure.delete(key: _tokenKey);
    } catch (_) {
      // Abaikan: token juga dihapus dari prefs di bawah.
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  Future<String?> _readSecure() async {
    try {
      final value = await _secure.read(key: _tokenKey);
      return value == null || value.isEmpty ? null : value;
    } catch (_) {
      return null;
    }
  }

  Future<bool> _writeSecure(String token) async {
    try {
      await _secure.write(key: _tokenKey, value: token);
      return true;
    } catch (_) {
      return false;
    }
  }
}
