import 'package:flutter/material.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import '../../../core/theme/liquid_glass_theme.dart';

/// Main hero card: an accent gradient underneath a thick, bevelled glass
/// surface. The glass refracts the gradient while the headline and CTA sit on
/// top of it.
class HomeHeroBanner extends StatelessWidget {
  const HomeHeroBanner({
    super.key,
    required this.tagline,
    required this.onExplore,
  });

  final String tagline;
  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textColor = scheme.onPrimary;

    return SizedBox(
      height: 202,
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(32),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [scheme.primary, scheme.primaryContainer],
              ),
            ),
          ),
          Positioned(
            top: -76,
            right: -36,
            child: _HeroGlow(
              size: 220,
              color: textColor.withValues(alpha: 0.18),
            ),
          ),
          Positioned(
            bottom: -100,
            left: 52,
            child: _HeroGlow(
              size: 210,
              color: scheme.tertiary.withValues(alpha: 0.18),
            ),
          ),
          Positioned(
            right: -26,
            bottom: -34,
            child: Icon(
              Icons.directions_bus_filled_rounded,
              size: 190,
              color: textColor.withValues(alpha: 0.08),
            ),
          ),
          // Sampel backdrop hero dibuat sendiri (bukan memakai layer daftar)
          // agar tetap mengikuti gradient saat daftar di-scroll. Capture kecil
          // membatasi pembacaan backdrop ke area kartu, bukan seluruh layar.
          LiquidGlassCapture(
            child: GlassGlowLayer(
              child: LiquidGlass.withOwnLayer(
                settings: AppGlassTheme.settings(
                  context,
                  tintAmount: 0.22,
                  // Kaca bening dengan tepi 3D: depth mengatur tebal bevel,
                  // splay mengatur sebaran refraksi. Frost sangat kecil agar
                  // gradient di belakangnya tetap tajam seperti kaca asli.
                  frost: 0.8,
                  depth: 10,
                  splay: 22,
                  highlight: 0.9,
                  bevelShadowStrength: 0,
                ),
                shape: const LiquidRoundedSuperellipse(borderRadius: 32),
                appearance: AppGlassTheme.appearance(
                  context,
                  tint: scheme.primary,
                  opacity: 0.16,
                ),
                shadows: AppGlassTheme.shadows(
                  context,
                  color: scheme.primary,
                  opacity: 0.18,
                  blur: 14,
                  offset: const Offset(0, 8),
                ),
                child: GlassGlow(
                  glowColor: textColor.withValues(alpha: 0.20),
                  glowRadius: 0.7,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _HeroBadge(color: textColor),
                        const SizedBox(height: 11),
                        SizedBox(
                          width: 220,
                          child: Text(
                            tagline,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: textColor,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              height: 1.22,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ),
                        const Spacer(),
                        _ExploreCta(onTap: onExplore),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroBadge extends StatelessWidget {
  const _HeroBadge({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Text(
        'PERJALANAN TANPA RIBET',
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

class _ExploreCta extends StatelessWidget {
  const _ExploreCta({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      label: 'Jelajahi PO Bus',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          decoration: BoxDecoration(
            color: scheme.surface.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(100),
            boxShadow: [
              BoxShadow(
                color: scheme.shadow.withValues(alpha: 0.16),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Jelajahi PO Bus',
                style: TextStyle(
                  color: scheme.onSurface,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 7),
              Icon(
                Icons.arrow_forward_rounded,
                size: 15,
                color: scheme.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroGlow extends StatelessWidget {
  const _HeroGlow({required this.size, required this.color});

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
