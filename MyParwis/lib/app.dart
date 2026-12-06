import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/login_page.dart';
import 'features/shell/main_shell.dart';
import 'features/splash/splash_page.dart';
import 'features/admin/admin_dashboard_page.dart';
import 'state/app_state.dart';

class MyParwisApp extends StatelessWidget {
  const MyParwisApp({super.key, this.initialState});

  /// Optional pre-built state, mainly for widget tests.
  final AppState? initialState;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => initialState ?? (AppState()..init()),
      child: Consumer<AppState>(
        builder: (context, state, _) {
          return MaterialApp(
            title: 'MyParwis',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.dark(state.settings.accent),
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