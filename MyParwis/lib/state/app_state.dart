import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/config/app_config.dart';
import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../core/storage/token_storage.dart';
import '../models/app_settings.dart';
import '../models/app_user.dart';
import '../models/auth_session.dart';
import '../services/admin_service.dart';
import '../services/auth_service.dart';
import '../services/booking_service.dart';
import '../services/bus_service.dart';
import '../services/settings_service.dart';

class AppState extends ChangeNotifier {
  AppState({
    ApiClient? client,
    TokenStorage? tokenStorage,
    AuthService? authService,
    SettingsService? settingsService,
    BusService? busService,
    BookingService? bookingService,
    AdminService? adminService,
    this.autoDetectServer = true,
  })  : _client = client ?? ApiClient(),
        _tokenStorage = tokenStorage ?? TokenStorage() {
    this.authService = authService ?? AuthService(_client);
    this.settingsService = settingsService ?? SettingsService(_client);
    this.busService = busService ?? BusService(_client);
    this.bookingService = bookingService ?? BookingService(_client);
    this.adminService = adminService ?? AdminService(_client);
  }

  final ApiClient _client;
  final TokenStorage _tokenStorage;

  /// Can be disabled by tests so startup never touches the network.
  final bool autoDetectServer;

  late final AuthService authService;
  late final SettingsService settingsService;
  late final BusService busService;
  late final BookingService bookingService;
  late final AdminService adminService;

  /// Increments whenever a booking is created, paid, or cancelled so the
  /// bookings list can refresh without polling.
  final ValueNotifier<int> bookingChanges = ValueNotifier<int>(0);

  AppSettings settings = AppSettings.fallback;
  AppUser? user;
  String? token;
  bool isBootstrapping = true;
  bool isBusy = false;
  bool _disposed = false;

  bool get isAuthenticated => user != null;

  bool get isAdmin => user?.role == 'admin';

  String get apiBaseUrl => _client.baseUrl;

  /// Simpan alamat server baru dan langsung dipakai oleh semua request.
  /// Berguna untuk HP fisik yang harus memakai IP LAN komputer, bukan
  /// `10.0.2.2` (alamat khusus emulator Android).
  Future<String> updateApiBaseUrl(String raw) async {
    if (!AppConfig.isValidBaseUrl(raw)) {
      throw const ApiException(
        message:
            'Alamat server tidak valid. Contoh: http://192.168.0.9:8000/api',
      );
    }

    final normalized = AppConfig.normalizeBaseUrl(raw);
    AppConfig.setRuntimeBaseUrl(normalized);
    _client.baseUrl = normalized;
    try {
      await _tokenStorage.saveApiBaseUrl(normalized);
    } catch (_) {
      // Alamat tetap dipakai untuk sesi ini meski penyimpanan gagal.
    }
    notifyListeners();
    return normalized;
  }

  /// Memeriksa apakah backend dan database bisa dihubungi.
  /// Dipakai tombol "Tes koneksi" di halaman login agar masalah jaringan
  /// langsung terlihat tanpa harus menebak-nebak.
  Future<String> checkConnection() async {
    try {
      final result = await _client.get('/health');
      final database = result['database']?.toString() ?? 'tidak diketahui';
      final status = result['status']?.toString() ?? '';
      if (status == 'ok') {
        return 'Server MyParwis terhubung (database: $database).';
      }
      return 'Server merespons, tetapi database: $database.';
    } on ApiException catch (error) {
      return error.message;
    } catch (_) {
      return 'Tidak dapat terhubung ke server MyParwis.';
    }
  }

  Future<void> init() async {
    final stopwatch = Stopwatch()..start();

    final hasSavedServer = await _restoreServerUrl();
    // Built-in addresses (127.0.0.1 / 10.0.2.2) may be stale after moving
    // between USB and emulator, so re-check them. A custom LAN/remote address
    // chosen by the user is always trusted.
    final savedIsBuiltIn =
        hasSavedServer && AppConfig.apiCandidates.contains(_client.baseUrl);
    if (autoDetectServer &&
        !AppConfig.hasExplicitOverride &&
        (!hasSavedServer || savedIsBuiltIn)) {
      await _autoDetectServerUrl();
    }

    // Only wait for the session when a token exists; a guest can go straight
    // to the login screen without any network round-trip.
    await _restoreSession(timeout: AppConfig.startupTimeout);

    // Settings only affect branding/accent. Load them in the background so a
    // slow or unreachable backend never keeps the splash screen visible.
    unawaited(
      _loadSettings(timeout: AppConfig.startupTimeout).then((_) {
        if (!_disposed) {
          notifyListeners();
        }
      }),
    );

    const minimumSplash = Duration(milliseconds: 800);
    final elapsed = stopwatch.elapsed;
    if (elapsed < minimumSplash) {
      await Future.delayed(minimumSplash - elapsed);
    }

    if (_disposed) {
      return;
    }
    isBootstrapping = false;
    notifyListeners();
  }

  /// Returns true when a server address chosen by the user was restored.
  Future<bool> _restoreServerUrl() async {
    try {
      final saved = await _tokenStorage.readApiBaseUrl();
      if (saved == null || !AppConfig.isValidBaseUrl(saved)) {
        return false;
      }
      final normalized = AppConfig.normalizeBaseUrl(saved);
      AppConfig.setRuntimeBaseUrl(normalized);
      _client.baseUrl = normalized;
      return true;
    } catch (_) {
      // Abaikan kegagalan storage; alamat default platform tetap dipakai.
      return false;
    }
  }

  /// Picks the first reachable address (USB `adb reverse`, then the Android
  /// emulator host). The detected address is only kept for this session; the
  /// user's explicit choice in "Ubah server" is still what gets persisted.
  Future<void> _autoDetectServerUrl() async {
    for (final candidate in AppConfig.apiCandidates) {
      final reachable = await ApiClient.canReach(candidate);
      if (!reachable) {
        continue;
      }
      final normalized = AppConfig.normalizeBaseUrl(candidate);
      AppConfig.setRuntimeBaseUrl(normalized);
      _client.baseUrl = normalized;
      return;
    }
  }

  Future<void> _restoreSession({Duration? timeout}) async {
    try {
      final saved = await _tokenStorage.readToken();
      if (saved == null || saved.isEmpty) {
        return;
      }

      _client.token = saved;
      token = saved;
      user = await authService.me(timeout: timeout);
    } catch (error) {
      if (error is ApiException && error.statusCode == 401) {
        await _clearSession();
      } else {
        // Keep the stored token so the session can recover on a later launch.
        _client.token = null;
        token = null;
        user = null;
      }
    }
  }

  Future<void> _loadSettings({Duration? timeout}) async {
    try {
      settings = await settingsService.fetch(timeout: timeout);
    } catch (_) {
      settings = AppSettings.fallback;
    }
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    isBusy = true;
    notifyListeners();

    try {
      final session = await authService.login(email: email, password: password);
      await _applySession(session);
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String passwordConfirmation,
  }) async {
    isBusy = true;
    notifyListeners();

    try {
      final session = await authService.register(
        name: name,
        email: email,
        phone: phone,
        password: password,
        passwordConfirmation: passwordConfirmation,
      );
      await _applySession(session);
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    try {
      await authService.logout();
    } catch (_) {
      // Ignore network failures; local session still needs to be cleared.
    }
    await _clearSession();
    notifyListeners();
  }

  Future<void> refreshSettings() async {
    await _loadSettings();
    notifyListeners();
  }

  void markBookingChanged() {
    bookingChanges.value++;
  }

  @override
  void dispose() {
    _disposed = true;
    bookingChanges.dispose();
    super.dispose();
  }

  Future<void> _applySession(AuthSession session) async {
    token = session.token;
    user = session.user;
    _client.token = session.token;
    await _tokenStorage.saveToken(session.token);
  }

  Future<void> _clearSession() async {
    token = null;
    user = null;
    _client.token = null;
    await _tokenStorage.clear();
  }
}

enum AppUserRole { customer, admin }
