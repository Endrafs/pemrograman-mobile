import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../shared/widgets/floating_nav_bar.dart';
import '../bookings/bookings_page.dart';
import '../buses/bus_list_page.dart';
import '../home/home_page.dart';
import '../profile/profile_page.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  static const Duration _pageTransitionDuration = Duration(milliseconds: 320);

  int _index = 0;
  int _navigationToken = 0;
  int? _animatingTo;
  late final PageController _controller;
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _controller = PageController();
    _pages = [
      HomePage(onOpenBuses: () => _select(1), onOpenProfile: () => _select(3)),
      const BusListPage(),
      BookingsPage(onOpenBuses: () => _select(1)),
      const ProfilePage(),
    ];
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _select(int index) {
    if (_index == index) {
      return;
    }

    // Update the bar immediately so the lens starts moving with the tap, then
    // slide the PageView to the requested tab.
    setState(() => _index = index);
    if (!_controller.hasClients) {
      return;
    }

    final token = ++_navigationToken;
    _animatingTo = index;
    _controller
        .animateToPage(
          index,
          duration: _pageTransitionDuration,
          curve: Curves.easeOutCubic,
        )
        .whenComplete(() {
          if (!mounted || token != _navigationToken) {
            return;
          }
          _animatingTo = null;

          // A swipe can interrupt the animation. Re-sync with wherever the
          // PageView actually settled so the nav bar never lies about it.
          final settled = _controller.page?.round();
          if (settled != null && settled != _index) {
            setState(() => _index = settled);
          }
        });
  }

  void _onPageChanged(int index) {
    // Ignore intermediate pages while `animateToPage` slides across a long
    // distance; the completion handler above corrects the final index.
    if (_animatingTo != null) {
      return;
    }
    if (_index != index) {
      setState(() => _index = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.black,
      extendBody: true,
      body: PageView(
        controller: _controller,
        onPageChanged: _onPageChanged,
        physics: const PageScrollPhysics(),
        children: [
          for (var i = 0; i < _pages.length; i++)
            _KeepAlivePage(active: i == _index, child: _pages[i]),
        ],
      ),
      bottomNavigationBar: FloatingNavBar(
        selectedIndex: _index,
        onSelected: _select,
        items: const [
          FloatingNavItem(
            icon: Icons.home_outlined,
            activeIcon: Icons.home_rounded,
            label: 'Beranda',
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
            icon: Icons.person_outline_rounded,
            activeIcon: Icons.person_rounded,
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

/// Keeps a tab alive while it is offscreen and pauses its animations.
///
/// [PageView] disposes offscreen children unless they ask to be kept alive.
/// Wrapping each page keeps scroll positions and form state, while
/// [TickerMode] stops fireflies and other looping animations on hidden tabs.
class _KeepAlivePage extends StatefulWidget {
  const _KeepAlivePage({required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  State<_KeepAlivePage> createState() => _KeepAlivePageState();
}

class _KeepAlivePageState extends State<_KeepAlivePage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return TickerMode(enabled: widget.active, child: widget.child);
  }
}
