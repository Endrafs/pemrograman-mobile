import 'package:flutter/material.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/layout_metrics.dart';
import '../../core/theme/liquid_glass_theme.dart';
import '../../models/bus.dart';
import '../../state/app_state.dart';
import '../buses/bus_detail_page.dart';
import '../buses/bus_list_page.dart';
import 'widgets/destination_glass_card.dart';
import 'widgets/glass_bus_card.dart';
import 'widgets/home_backdrop.dart';
import 'widgets/home_header.dart';
import 'widgets/home_hero_banner.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, this.onOpenBuses, this.onOpenProfile});

  final VoidCallback? onOpenBuses;
  final VoidCallback? onOpenProfile;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Bus> _buses = const [];
  List<Destination> _destinations = const [];
  bool _loadingBuses = true;
  String? _busError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loadingBuses = true;
        _busError = null;
      });
    }

    final state = context.read<AppState>();

    await Future.wait([
      _loadBuses(state),
      _loadDestinations(state),
      state.refreshSettings(),
    ]);
  }

  Future<void> _loadBuses(AppState state) async {
    try {
      final buses = await state.busService.fetchBuses();
      if (!mounted) {
        return;
      }
      setState(() => _buses = buses);
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _busError = error is ApiException
            ? error.message
            : 'PO Bus gagal dimuat.';
      });
    } finally {
      if (mounted) {
        setState(() => _loadingBuses = false);
      }
    }
  }

  Future<void> _loadDestinations(AppState state) async {
    try {
      final destinations = await state.busService.fetchDestinations();
      if (!mounted) {
        return;
      }
      setState(() => _destinations = destinations);
    } catch (_) {
      // Destinations are optional on the home screen.
    }
  }

  void _openBuses() {
    if (widget.onOpenBuses != null) {
      widget.onOpenBuses!();
      return;
    }
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const BusListPage()));
  }

  void _openSearch() {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const BusListPage()));
  }

  void _openDetail(Bus bus) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => BusDetailPage(bus: bus)));
  }

  void _showDestination(Destination destination) {
    final scheme = Theme.of(context).colorScheme;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: scheme.surfaceContainerHigh,
      showDragHandle: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (sheetContext) {
        final sheetScheme = Theme.of(sheetContext).colorScheme;

        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: sheetScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: sheetScheme.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      Icons.place_rounded,
                      color: sheetScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          destination.name,
                          style: TextStyle(
                            color: sheetScheme.onSurface,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Biaya tambahan ${destination.additionalPriceLabel}',
                          style: TextStyle(
                            color: sheetScheme.onSurfaceVariant,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                'Biaya tujuan akan ditambahkan ke total sewa PO Bus saat Anda membuat pesanan.',
                style: TextStyle(
                  color: sheetScheme.onSurfaceVariant,
                  fontSize: 12.5,
                  height: 1.55,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    _openBuses();
                  },
                  child: const Text('Lihat PO Bus tersedia'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final settings = state.settings;
    final user = state.user;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: scheme.surface,
      extendBody: true,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const RepaintBoundary(child: HomeBackdrop()),
          SafeArea(
            bottom: false,
            // One glass layer outside the scrolling list. The layer stays
            // anchored to the viewport while its shapes scroll with the
            // content, so the backdrop sample cannot lag behind and show a
            // stale strip of the background (the scroll bug in Revision/1.png).
            // Shapes that need their own local backdrop (the hero gradient)
            // opt out with a small `LiquidGlassCapture`.
            child: LiquidGlassLayer(
              settings: AppGlassTheme.settings(
                context,
                tintAmount: 0.20,
                // Tanpa frost: seluruh chrome beranda berbagi satu sampel dan
                // tetap ringan saat daftar di-scroll. Depth/splay memberi
                // pantulan tepi yang jelas tanpa membuat latar buram.
                frost: 0,
                depth: 10,
                splay: 24,
                bevelShadowStrength: 0.02,
              ),
              defaultAppearance: AppGlassTheme.appearance(
                context,
                opacity: 0.09,
              ),
              child: RefreshIndicator(
                onRefresh: _load,
                color: scheme.primary,
                backgroundColor: scheme.surfaceContainerHigh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    20,
                    14,
                    20,
                    floatingNavScrollPadding(context),
                  ),
                  children: [
                    HomeHeader(
                      settings: settings,
                      initial: user?.initial ?? 'M',
                      firstName: user?.firstName ?? 'Sahabat',
                      avatarUrl: user?.photoUrl,
                      onSearch: _openSearch,
                      onProfileTap: widget.onOpenProfile,
                    ),
                    const SizedBox(height: 24),
                    HomeHeroBanner(
                      tagline: settings.tagline,
                      onExplore: _openBuses,
                    ),
                    if (_destinations.isNotEmpty) ...[
                      const SizedBox(height: 28),
                      _SectionTitle(
                        title: 'Tujuan populer',
                        trailing: '${_destinations.length} tujuan',
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 116,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          scrollCacheExtent: const ScrollCacheExtent.pixels(
                            120,
                          ),
                          itemCount: _destinations.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 10),
                          itemBuilder: (context, index) {
                            final destination = _destinations[index];
                            return DestinationGlassCard(
                              destination: destination,
                              index: index,
                              onTap: () => _showDestination(destination),
                            );
                          },
                        ),
                      ),
                    ],
                    const SizedBox(height: 28),
                    _SectionTitle(
                      title: 'PO Bus pilihan',
                      action: TextButton(
                        onPressed: _openBuses,
                        style: TextButton.styleFrom(
                          foregroundColor: scheme.primary,
                          minimumSize: const Size(0, 32),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text('Lihat semua'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildBusSection(scheme),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBusSection(ColorScheme scheme) {
    if (_loadingBuses && _buses.isEmpty) {
      return SizedBox(
        height: 304,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          scrollCacheExtent: const ScrollCacheExtent.pixels(120),
          itemCount: 2,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (_, _) => Container(
            width: 268,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.6),
              ),
            ),
          ),
        ),
      );
    }

    if (_busError != null) {
      return _InlineError(message: _busError!, onRetry: _load);
    }

    if (_buses.isEmpty) {
      return const _InlineError(
        message: 'Belum ada PO Bus yang tersedia saat ini.',
      );
    }

    return SizedBox(
      height: 304,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        scrollCacheExtent: const ScrollCacheExtent.pixels(120),
        itemCount: _buses.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final bus = _buses[index];
          return GlassBusCard(
            bus: bus,
            width: 268,
            onTap: () => _openDetail(bus),
          );
        },
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, this.trailing, this.action});

  final String title;
  final String? trailing;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: scheme.onSurface,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (trailing != null)
          Text(
            trailing!,
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11),
          ),
        if (action != null) action!,
      ],
    );
  }
}

class _InlineError extends StatelessWidget {
  const _InlineError({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded, color: scheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontSize: 12.5,
                height: 1.45,
              ),
            ),
          ),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(foregroundColor: scheme.primary),
              child: const Text('Coba'),
            ),
        ],
      ),
    );
  }
}
