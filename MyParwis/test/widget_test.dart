import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myparwis/app.dart';
import 'package:myparwis/core/config/app_config.dart';
import 'package:myparwis/core/network/api_client.dart';
import 'package:myparwis/features/admin/widgets/admin_widgets.dart';
import 'package:myparwis/features/splash/splash_page.dart';
import 'package:myparwis/models/app_settings.dart';
import 'package:myparwis/services/settings_service.dart';
import 'package:myparwis/shared/widgets/brand_mark.dart';
import 'package:myparwis/state/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('app settings parses accent color from hex', () {
    final settings = AppSettings.fromJson({
      'company_name': 'MyParwis',
      'accent_color': '#22C55E',
      'dp_percentage': 40,
    });

    expect(settings.accent, const Color(0xFF22C55E));
    expect(settings.dpPercentage, 40);
  });

  test('normalizes server urls for emulator and physical devices', () {
    expect(
      AppConfig.normalizeBaseUrl('192.168.0.9:8000'),
      'http://192.168.0.9:8000/api',
    );
    expect(
      AppConfig.normalizeBaseUrl('http://192.168.0.9:8000/'),
      'http://192.168.0.9:8000/api',
    );
    expect(
      AppConfig.normalizeBaseUrl('http://192.168.0.9:8000/api/'),
      'http://192.168.0.9:8000/api',
    );
    expect(AppConfig.isValidBaseUrl('192.168.0.9:8000'), isTrue);
    expect(AppConfig.isValidBaseUrl('bukan url'), isFalse);
  });

  test('android tries the usb address before the emulator address', () {
    expect(AppConfig.apiCandidates.first, 'http://127.0.0.1:8000/api');
    expect(AppConfig.apiCandidates, contains('http://10.0.2.2:8000/api'));
  });

  test('startup does not wait for the settings request', () async {
    SharedPreferences.setMockInitialValues({});
    AppConfig.setRuntimeBaseUrl(null);
    addTearDown(() => AppConfig.setRuntimeBaseUrl(null));

    final state = AppState(
      settingsService: _HangingSettingsService(),
      autoDetectServer: false,
    );
    addTearDown(state.dispose);

    final started = DateTime.now();
    await state.init();
    final elapsed = DateTime.now().difference(started);

    expect(state.isBootstrapping, isFalse);
    expect(elapsed, lessThan(const Duration(seconds: 2)));
  });

  testWidgets('splash content is centered on the screen', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = AppState(autoDetectServer: false);

    await tester.pumpWidget(MyParwisApp(initialState: state));
    await tester.pump();

    expect(find.byType(SplashPage), findsOneWidget);

    final logoCenter = tester.getCenter(find.byType(BrandMark));
    final loadingCenter = tester.getCenter(
      find.text('Menyiapkan perjalanan Anda...'),
    );

    expect(logoCenter.dx, closeTo(215, 1.0));
    expect(loadingCenter.dx, closeTo(215, 1.0));
  });

  test('saves a custom api base url and applies it immediately', () async {
    SharedPreferences.setMockInitialValues({});
    AppConfig.setRuntimeBaseUrl(null);
    addTearDown(() => AppConfig.setRuntimeBaseUrl(null));

    final state = AppState();
    final saved = await state.updateApiBaseUrl('192.168.0.9:8000');

    expect(saved, 'http://192.168.0.9:8000/api');
    expect(state.apiBaseUrl, 'http://192.168.0.9:8000/api');
  });

  testWidgets('login page is shown for guests and validates empty fields', (
    tester,
  ) async {
    final state = AppState()..isBootstrapping = false;

    await tester.pumpWidget(MyParwisApp(initialState: state));
    await _pumpUi(tester);

    expect(find.text('Selamat datang kembali'), findsOneWidget);
    expect(find.byKey(const Key('login_google')), findsOneWidget);
    expect(find.text('Masuk dengan Google'), findsOneWidget);
    // Pintasan akun demo sudah dihapus dari layar login.
    expect(find.text('Akun demo'), findsNothing);
    expect(find.text('rian@myparwis.test • password'), findsNothing);

    await tester.tap(find.byKey(const Key('login_submit')));
    await _pumpUi(tester);

    expect(find.text('Email wajib diisi.'), findsOneWidget);
    expect(find.text('Password wajib diisi.'), findsOneWidget);
  });

  testWidgets('login page can change the server address with validation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    AppConfig.setRuntimeBaseUrl(null);
    addTearDown(() => AppConfig.setRuntimeBaseUrl(null));

    final state = AppState()..isBootstrapping = false;

    await tester.pumpWidget(MyParwisApp(initialState: state));
    await _pumpUi(tester);

    await tester.tap(find.byKey(const Key('login_server_settings')));
    await _pumpUi(tester);

    expect(find.text('Alamat server'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('server_url_field')),
      'bukan url',
    );
    await tester.tap(find.byKey(const Key('server_url_save')));
    await _pumpUi(tester);

    expect(find.text('Contoh: http://192.168.0.9:8000/api'), findsOneWidget);
  });

  testWidgets('connection test reports a healthy server without errors', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    AppConfig.setRuntimeBaseUrl(null);
    addTearDown(() => AppConfig.setRuntimeBaseUrl(null));

    final client = MockClient((request) async {
      expect(request.url.path, endsWith('/health'));
      return http.Response(
        jsonEncode({'status': 'ok', 'database': 'connected'}),
        200,
        headers: {'content-type': 'application/json'},
      );
    });

    final state = AppState(client: ApiClient(client: client))
      ..isBootstrapping = false;

    await tester.pumpWidget(MyParwisApp(initialState: state));
    await _pumpUi(tester);

    final button = find.byKey(const Key('login_check_connection'));
    await tester.ensureVisible(button);
    await _pumpUi(tester);
    await tester.tap(button);
    await _pumpUi(tester);

    expect(find.textContaining('Server MyParwis terhubung'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('admin stat cards fit inside a narrow dashboard row', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: EdgeInsets.all(20),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: AdminStatCard(
                      icon: Icons.directions_bus_filled_rounded,
                      label: 'Total armada',
                      value: '12',
                      unit: 'Unit',
                      caption: '9 aktif',
                      color: Colors.green,
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: AdminStatCard(
                      icon: Icons.account_balance_wallet_rounded,
                      label: 'Pendapatan',
                      value: 'Rp 12,5 M',
                      caption: 'terverifikasi',
                      color: Colors.purple,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await _pumpUi(tester);

    expect(tester.takeException(), isNull);
  });
}

/// Advance a bounded number of frames instead of `pumpAndSettle`.
///
/// Aurora pages now contain a continuously animating firefly layer, so
/// `pumpAndSettle` would wait forever for frames to stop. A short fixed
/// sequence still lets route transitions, snack bars and async responses
/// finish before the assertions run.
Future<void> _pumpUi(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

class _HangingSettingsService extends SettingsService {
  _HangingSettingsService() : super(ApiClient());

  @override
  Future<AppSettings> fetch({Duration? timeout}) {
    return Completer<AppSettings>().future;
  }
}
