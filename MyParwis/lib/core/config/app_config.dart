import 'package:flutter/foundation.dart';

class AppConfig {
  const AppConfig._();

  static const String _override = String.fromEnvironment('API_BASE_URL');

  /// OAuth Client ID untuk login Google.
  ///
  /// Android membutuhkan **Web/server client ID** (`serverClientId`) agar
  /// plugin mengembalikan ID token. iOS/Web memakai client ID aplikasinya.
  /// Isi lewat:
  /// `--dart-define=GOOGLE_SERVER_CLIENT_ID=...`
  /// `--dart-define=GOOGLE_CLIENT_ID=...`
  static const String _googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );
  static const String _googleClientId = String.fromEnvironment(
    'GOOGLE_CLIENT_ID',
  );

  static String? get googleServerClientId => _nonEmpty(_googleServerClientId);

  static String? get googleClientId => _nonEmpty(_googleClientId);

  /// Apakah build ini membawa konfigurasi Google yang cukup untuk dicoba.
  ///
  /// Bila belum diisi, tombol tetap tampil tetapi memberikan pesan yang jelas
  /// alih-alih membuka dialog Google yang pasti gagal.
  static bool get isGoogleSignInConfigured =>
      googleServerClientId != null || googleClientId != null;

  static String? _nonEmpty(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static String? _runtimeBaseUrl;

  /// Base URL used by [ApiClient]. A value saved from the login screen (or the
  /// compile-time `API_BASE_URL`) takes precedence over the platform default.
  static String get apiBaseUrl => _runtimeBaseUrl ?? defaultApiBaseUrl;

  /// Whether the build was started with `--dart-define=API_BASE_URL=...`.
  /// In that case the developer already chose the address explicitly, so the
  /// app should not auto-detect another one.
  static bool get hasExplicitOverride => _override.isNotEmpty;

  /// Default used when the user has not configured a server yet.
  ///
  /// Android defaults to `127.0.0.1`, which works for a physical phone connected
  /// over USB when `adb reverse tcp:8000 tcp:8000` is active (see
  /// `run_phone.sh`). The emulator-only `10.0.2.2` address is still tried
  /// automatically by [apiCandidates] so emulator development keeps working.
  static String get defaultApiBaseUrl {
    if (_override.isNotEmpty) {
      return normalizeBaseUrl(_override);
    }

    if (kIsWeb) {
      return 'http://127.0.0.1:8000/api';
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://127.0.0.1:8000/api';
    }

    return 'http://127.0.0.1:8000/api';
  }

  /// Addresses tried at startup when no server has been saved yet.
  ///
  /// Order matters: USB/`adb reverse` first (physical phone), then the Android
  /// emulator host. The first reachable address wins and is used for the
  /// session without overwriting the user's saved setting.
  static List<String> get apiCandidates {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return const ['http://127.0.0.1:8000/api'];
    }

    return const ['http://127.0.0.1:8000/api', 'http://10.0.2.2:8000/api'];
  }

  static void setRuntimeBaseUrl(String? value) {
    _runtimeBaseUrl = value == null || value.trim().isEmpty
        ? null
        : normalizeBaseUrl(value);
  }

  /// Accepts `192.168.0.9:8000`, `http://192.168.0.9:8000`, or a full
  /// `http://192.168.0.9:8000/api` and returns a clean API base URL.
  static String normalizeBaseUrl(String raw) {
    var value = raw.trim();
    if (value.isEmpty) {
      return value;
    }

    if (!value.contains('://')) {
      value = 'http://$value';
    }

    value = value.replaceAll(RegExp(r'/+$'), '');

    final uri = Uri.tryParse(value);
    if (uri == null) {
      return value;
    }

    final path = uri.path;
    if (path.isEmpty || path == '/') {
      value = '$value/api';
    }

    return value;
  }

  static bool isValidBaseUrl(String raw) {
    final value = raw.trim();
    if (value.isEmpty || value.contains(RegExp(r'\s'))) {
      return false;
    }

    final uri = Uri.tryParse(normalizeBaseUrl(value));
    if (uri == null || uri.host.isEmpty) {
      return false;
    }
    return (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.userInfo.isEmpty;
  }

  /// Human friendly hint shown when a physical device cannot reach the API.
  static String get physicalDeviceHint {
    if (kIsWeb) {
      return 'Jalankan backend di komputer ini.';
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'USB: aktifkan adb reverse lalu pakai http://127.0.0.1:8000/api • '
          'Wi-Fi: http://<IP-komputer>:8000/api (jaringan sama).';
    }
    return 'Gunakan http://127.0.0.1:8000/api saat backend berjalan di komputer ini.';
  }

  /// Batas waktu request biasa. Cukup longgar untuk jaringan lokal, tetapi
  /// tidak membuat pengguna menunggu terlalu lama saat server salah alamat.
  static const Duration requestTimeout = Duration(seconds: 12);

  /// Batas waktu saat aplikasi pertama dibuka. Startup tidak boleh tertahan
  /// lama hanya karena backend sedang tidak dapat dihubungi.
  static const Duration startupTimeout = Duration(seconds: 3);

  /// Waktu tunggu singkat saat mendeteksi alamat server yang aktif.
  static const Duration detectionTimeout = Duration(milliseconds: 900);
}
