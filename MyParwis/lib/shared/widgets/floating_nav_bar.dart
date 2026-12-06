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

/// A floating, liquid-glass navigation bar with a sliding active pill,
/// springy press feedback, and a soft accent glow.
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

class _FloatingNavBarState extends State<FloatingNavBar> {
  int? _pressedIndex;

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
              borderRadius: 30,
              blur: 28,
              opacity: 0.10,
              tint: AppColors.glass,
              glowColor: accent,
              glowOpacity: 0.28,
              padding: const EdgeInsets.all(8),
              child: SizedBox(
                height: 64,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final itemWidth =
                        constraints.maxWidth / widget.items.length;

                    return Stack(
                      children: [
                        AnimatedPositioned(
                          duration: const Duration(milliseconds: 420),
                          curve: Curves.easeOutCubic,
                          left: widget.selectedIndex * itemWidth + 4,
                          top: 4,
                          bottom: 4,
                          width: itemWidth - 8,
                          child: IgnorePointer(
                            child: _ActivePill(accent: accent),
                          ),
                        ),
                        Row(
                          children: [
                            for (var i = 0; i < widget.items.length; i++)
                              Expanded(
                                child: _NavButton(
                                  item: widget.items[i],
                                  selected: i == widget.selectedIndex,
                                  pressed: _pressedIndex == i,
                                  accent: accent,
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
}

class _ActivePill extends StatelessWidget {
  const _ActivePill({required this.accent});

  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent,
            Color.lerp(accent, Colors.white, 0.24) ?? accent,
          ],
        ),
        border: Border.all(color: Colors.white.withOpacity(0.22)),
        boxShadow: [
          BoxShadow(
            color: accent.withOpacity(0.45),
            blurRadius: 20,
            offset: const Offset(0, 7),
          ),
        ],
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.item,
    required this.selected,
    required this.pressed,
    required this.accent,
    required this.onTapDown,
    required this.onTapCancel,
    required this.onTap,
  });

  final FloatingNavItem item;
  final bool selected;
  final bool pressed;
  final Color accent;
  final VoidCallback onTapDown;
  final VoidCallback onTapCancel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? Colors.white : AppColors.muted;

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
            margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 3),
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
                    tween: Tween(begin: selected ? 0.70 : 1.0, end: 1.0),
                    duration: const Duration(milliseconds: 620),
                    curve: Curves.elasticOut,
                    builder: (context, value, child) {
                      return Transform.scale(scale: value, child: child);
                    },
                    child: Icon(
                      selected ? item.activeIcon : item.icon,
                      size: 21,
                      color: color,
                      shadows: selected
                          ? [
                              Shadow(
                                color: Colors.white.withOpacity(0.35),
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
