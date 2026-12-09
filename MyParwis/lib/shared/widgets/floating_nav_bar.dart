import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:myparwis/core/theme/app_colors.dart';
import 'package:myparwis/core/theme/glassmorphism.dart';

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

/// A floating, liquid-glass navigation bar inspired by iOS 26.
///
/// The active indicator is a translucent glass "lens" instead of a solid
/// coloured pill. While switching tabs the lens stretches like a drop of
/// liquid: the leading edge travels first and the trailing edge follows, so
/// the capsule grows and shrinks on its way to the next item.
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
  static const double _inset = 5;
  static const double _barHeight = 64;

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
      duration: const Duration(milliseconds: 520),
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
    final accent = widget.accent ?? Theme.of(context).colorScheme.primary;
    final activeColor = AppColors.isDark ? Colors.white : AppColors.violet;

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(18, 0, 18, 14),
      child: Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: SizedBox(
            width: double.infinity,
            child: LiquidGlass(
              borderRadius: 32,
              blur: 30,
              opacity: 0.06,
              tint: AppColors.glass,
              glowColor: accent,
              glowOpacity: 0.24,
              padding: const EdgeInsets.all(8),
              child: SizedBox(
                height: _barHeight,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final itemWidth =
                        constraints.maxWidth / widget.items.length;

                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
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
                            // The leading edge moves faster than the trailing
                            // edge, which stretches the lens while it travels.
                            final lead = Curves.easeOutCubic.transform(t);
                            final trail = Curves.easeInOutCubic.transform(t);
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

                            final lensWidth =
                                (lensRight - lensLeft).clamp(0.0, itemWidth * 2);

                            return Positioned(
                              left: lensLeft,
                              top: _inset,
                              bottom: _inset,
                              width: lensWidth,
                              child: IgnorePointer(
                                child: _GlassLens(accent: accent),
                              ),
                            );
                          },
                        ),
                        Row(
                          children: [
                            for (var i = 0; i < widget.items.length; i++)
                              Expanded(
                                child: _NavButton(
                                  item: widget.items[i],
                                  selected: i == widget.selectedIndex,
                                  pressed: _pressedIndex == i,
                                  activeColor: activeColor,
                                  onTapDown: () =>
                                      setState(() => _pressedIndex = i),
                                  onTapCancel: () =>
                                      setState(() => _pressedIndex = null),
                                  onTap: () => _handleTap(i),
                                ),
                              ),
                          ],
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
    );
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;
}

/// The moving liquid-glass lens behind the selected item.
class _GlassLens extends StatelessWidget {
  const _GlassLens({required this.accent});

  final Color accent;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(999);
    final topTint = AppColors.isDark
        ? Colors.white.withOpacity(0.16)
        : Colors.white.withOpacity(0.62);
    final bottomTint = AppColors.isDark
        ? Colors.white.withOpacity(0.03)
        : Colors.white.withOpacity(0.18);
    final borderColor = AppColors.isDark
        ? Colors.white.withOpacity(0.34)
        : Colors.white.withOpacity(0.85);

    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [topTint, bottomTint],
            ),
            border: Border.all(color: borderColor, width: 1),
            boxShadow: [
              BoxShadow(
                color: accent.withOpacity(AppColors.isDark ? 0.30 : 0.20),
                blurRadius: 20,
                spreadRadius: 0.5,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Align(
            alignment: Alignment.topCenter,
            child: FractionallySizedBox(
              widthFactor: 0.56,
              child: Container(
                height: 1.2,
                margin: const EdgeInsets.only(top: 5),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  gradient: LinearGradient(
                    colors: [
                      Colors.white.withOpacity(0),
                      Colors.white.withOpacity(
                        AppColors.isDark ? 0.55 : 0.9,
                      ),
                      Colors.white.withOpacity(0),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.item,
    required this.selected,
    required this.pressed,
    required this.activeColor,
    required this.onTapDown,
    required this.onTapCancel,
    required this.onTap,
  });

  final FloatingNavItem item;
  final bool selected;
  final bool pressed;
  final Color activeColor;
  final VoidCallback onTapDown;
  final VoidCallback onTapCancel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? activeColor : AppColors.muted;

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
          scale: pressed ? 0.82 : 1,
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
            decoration: BoxDecoration(
              color: pressed && !selected
                  ? Colors.white.withOpacity(0.06)
                  : Colors.transparent,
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
                                color: Colors.white.withOpacity(
                                  AppColors.isDark ? 0.35 : 0.0,
                                ),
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
