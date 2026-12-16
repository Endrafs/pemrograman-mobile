import 'package:flutter/material.dart';

import '../../../shared/widgets/firefly_layer.dart';

/// Immersive backdrop for the home screen: a theme surface plus a few softly
/// glowing ambient orbs and a slow field of fireflies. The glass above it
/// refracts and glints from these colours, which is what makes the liquid
/// glass feel alive instead of flat.
class HomeBackdrop extends StatelessWidget {
  const HomeBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Stack(
      fit: StackFit.expand,
      children: [
        // Bagian statis dipisah agar denyut kunang-kunang tidak memaksa orb
        // gradien digambar ulang setiap frame.
        Positioned.fill(
          child: RepaintBoundary(
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(color: scheme.surface),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        scheme.surface,
                        scheme.surfaceContainerLow,
                        scheme.surface,
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: -180,
                  right: -140,
                  child: _GlowOrb(
                    size: 430,
                    color: scheme.primary.withValues(alpha: 0.25),
                  ),
                ),
                Positioned(
                  top: 260,
                  left: -180,
                  child: _GlowOrb(
                    size: 380,
                    color: scheme.tertiary.withValues(alpha: 0.18),
                  ),
                ),
                Positioned(
                  bottom: -220,
                  right: -130,
                  child: _GlowOrb(
                    size: 470,
                    color: scheme.primary.withValues(alpha: 0.12),
                  ),
                ),
              ],
            ),
          ),
        ),
        const Positioned.fill(child: FireflyLayer()),
      ],
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
        ),
      ),
    );
  }
}
