import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/glassmorphism.dart';
import '../../shared/widgets/brand_mark.dart';
import '../../shared/widgets/floating_nav_bar.dart';
import '../../shared/widgets/user_avatar.dart';
import '../../state/app_state.dart';
import 'admin_bookings_page.dart';
import 'admin_buses_page.dart';
import 'admin_overview_tab.dart';
import 'admin_payments_page.dart';
import 'admin_settings_page.dart';
import 'widgets/admin_widgets.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage>
    with SingleTickerProviderStateMixin {
  final ValueNotifier<int> _refresh = ValueNotifier<int>(0);
  final ValueNotifier<int> _busFormRequest = ValueNotifier<int>(0);
  late final AnimationController _switchController = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
    value: 1,
  );
  late final List<Widget> _pages;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _pages = [
      AdminOverviewTab(
        refresh: _refresh,
        onSelectTab: _select,
        onAddBus: _openBusForm,
      ),
      AdminBusesTab(
        refresh: _refresh,
        onChanged: _notifyChanged,
        formRequest: _busFormRequest,
      ),
      AdminBookingsTab(refresh: _refresh, onChanged: _notifyChanged),
      AdminPaymentsTab(refresh: _refresh, onChanged: _notifyChanged),
    ];
  }

  @override
  void dispose() {
    _switchController.dispose();
    _refresh.dispose();
    _busFormRequest.dispose();
    super.dispose();
  }

  void _notifyChanged() {
    _refresh.value++;
  }

  void _select(int index) {
    if (_index == index) {
      return;
    }
    setState(() => _index = index);
    _switchController.forward(from: 0);
  }

  void _openBusForm() {
    _select(1);
    _busFormRequest.value++;
  }

  Future<void> _openSettings() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const AdminSettingsPage()));
    _notifyChanged();
  }

  Future<void> _openWebPanel() async {
    final uri = Uri.parse('http://MyParwis/admin');
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      showAdminMessage(
        context,
        'Panel web tidak dapat dibuka. Akses http://MyParwis/admin dari browser.',
        isError: true,
      );
    }
  }

  Future<void> _logout() async {
    final ok = await confirmAdminAction(
      context,
      title: 'Keluar dari panel admin',
      message: 'Anda akan keluar dari sesi admin saat ini.',
      confirmLabel: 'Keluar',
      destructive: true,
    );
    if (!ok || !mounted) {
      return;
    }
    await context.read<AppState>().logout();
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final state = context.watch<AppState>();
    final settings = state.settings;
    final user = state.user;

    return Scaffold(
      backgroundColor: AppColors.black,
      extendBody: true,
      body: AuroraBackground(
        accent: accent,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _AdminHeader(
                accent: accent,
                logoUrl: settings.logoUrl,
                companyName: settings.companyName,
                tagline: settings.tagline,
                userName: user?.name ?? 'Administrator',
                avatarUrl: user?.photoUrl,
                onRefresh: _notifyChanged,
                onSettings: _openSettings,
                onOpenWebPanel: _openWebPanel,
                onLogout: _logout,
              ),
              Expanded(
                child: AnimatedBuilder(
                  animation: _switchController,
                  builder: (context, child) {
                    final progress = _switchController.value;
                    // Hanya geser halus, tanpa Opacity. Opacity pada seluruh
                    // isi tab memaksa saveLayer layar penuh tiap frame dan
                    // justru membuat transisi berat di perangkat lambat.
                    return Transform.translate(
                      offset: Offset(0, 10 * (1 - progress)),
                      child: child,
                    );
                  },
                  child: IndexedStack(
                    index: _index,
                    // Hentikan ticker (mis. FireflyLayer) pada tab yang tidak
                    // terlihat. Tanpa ini semua tab tetap beranimasi di
                    // belakang layar dan memakan frame budget.
                    children: [
                      for (var i = 0; i < _pages.length; i++)
                        TickerMode(enabled: i == _index, child: _pages[i]),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: FloatingNavBar(
        selectedIndex: _index,
        onSelected: _select,
        items: const [
          FloatingNavItem(
            icon: Icons.space_dashboard_outlined,
            activeIcon: Icons.space_dashboard_rounded,
            label: 'Dasbor',
          ),
          FloatingNavItem(
            icon: Icons.directions_bus_outlined,
            activeIcon: Icons.directions_bus_filled_rounded,
            label: 'PO Bus',
          ),
          FloatingNavItem(
            icon: Icons.receipt_long_outlined,
            activeIcon: Icons.receipt_long_rounded,
            label: 'Pesanan',
          ),
          FloatingNavItem(
            icon: Icons.account_balance_wallet_outlined,
            activeIcon: Icons.account_balance_wallet_rounded,
            label: 'Pembayaran',
          ),
        ],
      ),
    );
  }
}

class _AdminHeader extends StatelessWidget {
  const _AdminHeader({
    required this.accent,
    required this.onRefresh,
    required this.onSettings,
    required this.onOpenWebPanel,
    required this.onLogout,
    this.logoUrl,
    this.companyName,
    this.tagline,
    this.userName = 'Administrator',
    this.avatarUrl,
  });

  final Color accent;
  final VoidCallback onRefresh;
  final VoidCallback onSettings;
  final VoidCallback onOpenWebPanel;
  final VoidCallback onLogout;
  final String? logoUrl;
  final String? companyName;
  final String? tagline;
  final String userName;
  final String? avatarUrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 8, 8, 8),
      decoration: BoxDecoration(
        color: AppColors.black.withOpacity(0.55),
        border: Border(
          bottom: BorderSide(color: AppColors.border.withOpacity(0.75)),
        ),
      ),
      child: Row(
        children: [
          BrandMark(size: 40, logoUrl: logoUrl),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  companyName ?? 'MyParwis',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                  ),
                ),
                SizedBox(height: 1),
                Text(
                  tagline ?? 'Your Comfort is Our Priority',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 8.5,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          ),
          UserAvatar(
            name: userName,
            url: avatarUrl,
            size: 30,
            background: accent.withOpacity(0.16),
            foreground: accent,
            borderColor: accent.withOpacity(0.35),
            borderWidth: 1,
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: accent.withOpacity(0.12),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: accent.withOpacity(0.4)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.verified_user_rounded, size: 11, color: accent),
                const SizedBox(width: 4),
                Text(
                  'ADMIN',
                  style: TextStyle(
                    color: accent,
                    fontSize: 8.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Menu admin',
            icon: const Icon(Icons.menu_rounded, size: 22),
            color: AppColors.cardAlt,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            onSelected: (value) {
              switch (value) {
                case 'refresh':
                  onRefresh();
                  break;
                case 'settings':
                  onSettings();
                  break;
                case 'web':
                  onOpenWebPanel();
                  break;
                case 'logout':
                  onLogout();
                  break;
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'refresh',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.refresh_rounded, size: 19),
                  title: Text('Muat ulang data'),
                ),
              ),
              PopupMenuItem(
                value: 'settings',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.settings_outlined, size: 19),
                  title: Text('Pengaturan aplikasi'),
                ),
              ),
              PopupMenuItem(
                value: 'web',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.open_in_browser_rounded, size: 19),
                  title: Text('Panel web (MyParwis/admin)'),
                ),
              ),
              PopupMenuItem(
                value: 'logout',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.logout_rounded,
                    size: 19,
                    color: AppColors.danger,
                  ),
                  title: Text(
                    'Keluar',
                    style: TextStyle(color: AppColors.danger),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
