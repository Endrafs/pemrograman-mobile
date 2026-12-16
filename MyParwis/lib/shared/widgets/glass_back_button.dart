import 'package:flutter/material.dart';

import '../../core/theme/glassmorphism.dart';
import '../../core/theme/liquid_glass_theme.dart';

/// A circular liquid-glass back button.
///
/// Used instead of a plain `IconButton`/`Material` bubble so every back
/// control shares the same real glass look as the rest of the app.
class GlassBackButton extends StatelessWidget {
  const GlassBackButton({
    super.key,
    this.onPressed,
    this.tooltip = 'Kembali',
    this.size = 42,
    this.color,
    this.icon = Icons.arrow_back_rounded,
  });

  final VoidCallback? onPressed;
  final String tooltip;
  final double size;
  final Color? color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onPressed ?? () => Navigator.of(context).maybePop(),
          child: AppGlassTheme.fluid(
            stretch: 0.18,
            interactionScale: 0.92,
            child: LiquidGlass(
              width: size,
              height: size,
              borderRadius: size / 2,
              // Hint blur lama diturunkan; kaca tetap bening.
              blur: 8,
              opacity: 0.12,
              tint: scheme.surface,
              shadow: false,
              padding: EdgeInsets.zero,
              child: Center(
                child: Icon(
                  icon,
                  size: size * 0.46,
                  color: color ?? scheme.onSurface,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
