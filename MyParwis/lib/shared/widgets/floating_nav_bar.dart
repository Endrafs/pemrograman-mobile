import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import 'package:myparwis/core/theme/liquid_glass_theme.dart';

class FloatingNavItem {
  const FloatingNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
}

/// A floating bottom navigation bar made of real liquid glass.
///
/// The bar and the active indicator share one [LiquidGlassLayer] inside a
/// small [LiquidGlassCapture], so the whole bar costs one backdrop copy. The
/// indicator sits in a [LiquidGlassBlendGroup] and stretches/squashes while it
/// travels, which gives it the melt-and-flow behaviour of a liquid drop. When
/// Flutter GPU is not available the renderer falls back to `FakeGlass`
/// automatically.
class FloatingNavBar extends StatefulWidget {
  const FloatingNavBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    this.accent,
  });

  final List<FloatingNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final Color? accent;

  @override
  State<FloatingNavBar> createState() => _FloatingNavBarState();
}

class _FloatingNavBarState extends State<FloatingNavBar>
    with SingleTickerProviderStateMixin {
  static const double _inset = 6;
  static const double _barHeight = 66;

  late final AnimationController _lensController;
  int? _pressedIndex;
  late int _fromIndex;
  late int _toIndex;

  @override
  void initState() {
    super.initState();
    _fromIndex = widget.selectedIndex;
    _toIndex = widget.selectedIndex;
    _lensController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
      value: 1,
    );
  }

  @override
  void didUpdateWidget(covariant FloatingNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedIndex != oldWidget.selectedIndex) {
      // Start from the lens' current target so rapid taps stay smooth.
      _fromIndex = _toIndex;
      _toIndex = widget.selectedIndex;
      _lensController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _lensController.dispose();
    super.dispose();
  }

  void _handleTap(int index) {
    if (_pressedIndex != null) {
      setState(() => _pressedIndex = null);
    }
    if (index != widget.selectedIndex) {
      HapticFeedback.selectionClick();
      widget.onSelected(index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = widget.accent ?? scheme.primary;
    final barAppearance = AppGlassTheme.appearance(
      context,
      tint: scheme.surface,
      opacity: 0.30,
    );
    final lensAppearance = AppGlassTheme.appearance(
      context,
      tint: accent,
      opacity: 0.26,
    );

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(18, 0, 18, 14),
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SizedBox(
            width: double.infinity,
            // Capture kecil: hanya area bar yang dibaca ulang, bukan seluruh
            // layar. Ini membuat bar tetap ringan saat konten di belakangnya
            // bergerak/scroll.
            child: LiquidGlassCapture(
              child: LiquidGlassLayer(
                settings: AppGlassTheme.settings(
                  context,
                  tintAmount: 0.34,
                  // Bar tetap jernih. Ketebalan tepi (depth) dan sebaran
                  // refraksi (splay) membuatnya terlihat seperti potongan
                  // kaca, bukan panel buram.
                  frost: 0,
                  depth: 12,
                  splay: 28,
                  bevelShadowStrength: 0.02,
                ),
                defaultAppearance: barAppearance,
                child: LiquidGlassBlendGroup(
                  // Indikator melebur ke bar saat bergerak, seperti setetes
                  // cairan yang menyatu dengan permukaan kaca.
                  blend: 12,
                  child: SizedBox(
                    height: _barHeight + 12,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final itemWidth =
                            constraints.maxWidth / widget.items.length;

                        return Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned.fill(
                              child: LiquidGlass.grouped(
                                shape: const LiquidRoundedSuperellipse(
                                  borderRadius: 34,
                                ),
                                appearance: barAppearance,
                                shadows: AppGlassTheme.shadows(
                                  context,
                                  opacity: 0.12,
                                  blur: 12,
                                  offset: const Offset(0, 6),
                                ),
                                child: const SizedBox.expand(),
                              ),
                            ),
                            AnimatedBuilder(
                              animation: _lensController,
                              builder: (context, _) {
                                final left = _fromIndex * itemWidth + _inset;
                                final right =
                                    (_fromIndex + 1) * itemWidth - _inset;
                                final targetLeft =
                                    _toIndex * itemWidth + _inset;
                                final targetRight =
                                    (_toIndex + 1) * itemWidth - _inset;

                                final t = _lensController.value;
                                // The leading edge moves faster than the
                                // trailing edge, which stretches the lens while
                                // it travels.
                                final lead = Curves.easeOutCubic.transform(t);
                                final trail = Curves.easeInOutCubic.transform(
                                  t,
                                );
                                final movingRight = _toIndex >= _fromIndex;

                                final double lensLeft;
                                final double lensRight;
                                if (movingRight) {
                                  lensLeft = _lerp(left, targetLeft, trail);
                                  lensRight = _lerp(right, targetRight, lead);
                                } else {
                                  lensLeft = _lerp(left, targetLeft, lead);
                                  lensRight = _lerp(right, targetRight, trail);
                                }

                                final lensWidth = (lensRight - lensLeft).clamp(
                                  0.0,
                                  itemWidth * 2,
                                );

                                // 0 di kedua ujung, 1 di tengah perjalanan.
                                // Indikator memanjang horizontal sekaligus
                                // menyempit vertikal, seperti tetesan cair.
                                final travel = 4 * t * (1 - t);
                                final squash = 3.5 * travel;

                                return Positioned(
                                  left: lensLeft,
                                  top: _inset + squash,
                                  bottom: _inset + squash,
                                  width: lensWidth,
                                  child: IgnorePointer(
                                    child: LiquidGlass.grouped(
                                      shape: const LiquidOval(),
                                      appearance: lensAppearance,
                                      child: const SizedBox.expand(),
                                    ),
                                  ),
                                );
                              },
                            ),
                            Positioned.fill(
                              child: Row(
                                children: [
                                  for (var i = 0; i < widget.items.length; i++)
                                    Expanded(
                                      child: _NavButton(
                                        item: widget.items[i],
                                        selected: i == widget.selectedIndex,
                                        pressed: _pressedIndex == i,
                                        activeColor: scheme.onSurface,
                                        inactiveColor: scheme.onSurfaceVariant,
                                        onTapDown: () =>
                                            setState(() => _pressedIndex = i),
                                        onTapCancel: () => setState(
                                          () => _pressedIndex = null,
                                        ),
                                        onTap: () => _handleTap(i),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.item,
    required this.selected,
    required this.pressed,
    required this.activeColor,
    required this.inactiveColor,
    required this.onTapDown,
    required this.onTapCancel,
    required this.onTap,
  });

  final FloatingNavItem item;
  final bool selected;
  final bool pressed;
  final Color activeColor;
  final Color inactiveColor;
  final VoidCallback onTapDown;
  final VoidCallback onTapCancel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = selected ? activeColor : inactiveColor;

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => onTapDown(),
        onTapCancel: onTapCancel,
        onTap: onTap,
        child: AnimatedScale(
          scale: pressed ? 0.84 : 1,
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
            decoration: BoxDecoration(
              color: pressed && !selected
                  ? scheme.onSurface.withValues(alpha: 0.06)
                  : scheme.surface.withValues(alpha: 0),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TweenAnimationBuilder<double>(
                    key: ValueKey(selected),
                    tween: Tween(begin: selected ? 0.72 : 1.0, end: 1.0),
                    duration: const Duration(milliseconds: 620),
                    curve: Curves.elasticOut,
                    builder: (context, value, child) {
                      return Transform.scale(scale: value, child: child);
                    },
                    child: Icon(
                      selected ? item.activeIcon : item.icon,
                      size: 22,
                      color: color,
                      shadows: selected
                          ? [
                              Shadow(
                                color: activeColor.withValues(alpha: 0.35),
                                blurRadius: 8,
                              ),
                            ]
                          : null,
                    ),
                  ),
                  const SizedBox(height: 3),
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOut,
                    style: TextStyle(
                      color: color,
                      fontSize: 9.5,
                      height: 1.1,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      letterSpacing: 0.1,
                    ),
                    child: Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
