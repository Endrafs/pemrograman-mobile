import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/login_page.dart';
import 'features/shell/main_shell.dart';
import 'features/splash/splash_page.dart';
import 'features/admin/admin_dashboard_page.dart';
import 'state/app_state.dart';

class MyParwisApp extends StatefulWidget {
  const MyParwisApp({super.key, this.initialState});

  /// Optional pre-built state, mainly for widget tests.
  final AppState? initialState;

  @override
  State<MyParwisApp> createState() => _MyParwisAppState();
}

class _MyParwisAppState extends State<MyParwisApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() {
    // Mode "Ikuti sistem" perlu membangun ulang palet saat pengaturan
    // terang/gelap perangkat berubah.
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => widget.initialState ?? (AppState()..init()),
      // Bangun ulang MaterialApp hanya ketika aksen atau mode tema berubah.
      child: Selector<AppState, ({Color accent, ThemeMode mode})>(
        selector: (_, state) => (accent: state.accent, mode: state.themeMode),
        builder: (context, config, _) {
          final platformBrightness =
              WidgetsBinding.instance.platformDispatcher.platformBrightness;
          final brightness = switch (config.mode) {
            ThemeMode.light => Brightness.light,
            ThemeMode.dark => Brightness.dark,
            ThemeMode.system => platformBrightness,
          };
          AppColors.useBrightness(brightness);

          return MaterialApp(
            title: 'MyParwis',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.build(config.accent, brightness),
            themeMode: config.mode,
            themeAnimationDuration: const Duration(milliseconds: 240),
            home: const AuthGate(),
          );
        },
      ),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    if (state.isBootstrapping) {
      return const SplashPage();
    }

    if (!state.isAuthenticated) {
      return const LoginPage();
    }

    // Role-based routing: admin goes to dashboard, customer to main shell
    if (state.isAdmin) {
      return const AdminDashboardPage();
    }

    return const MainShell();
  }
}
