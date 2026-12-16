import 'package:flutter/material.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart' as lg;

import 'app_colors.dart';
import 'liquid_glass_theme.dart';
import '../../shared/widgets/firefly_layer.dart';

/// Custom clipper kept for backwards compatibility with older call sites.
class LiquidGlassClipper extends CustomClipper<Path> {
  const LiquidGlassClipper({
    this.topLeft = 20,
    this.topRight = 20,
    this.bottomLeft = 20,
    this.bottomRight = 20,
    this.amplitude = 20,
  });

  final double topLeft;
  final double topRight;
  final double bottomLeft;
  final double bottomRight;
  final double amplitude;

  @override
  Path getClip(Size size) {
    final path = Path();
    final width = size.width;
    final height = size.height;

    path.lineTo(0, height - bottomLeft);
    path.quadraticBezierTo(
      0,
      height - bottomLeft + amplitude,
      amplitude,
      height,
    );
    path.quadraticBezierTo(
      width / 2 - amplitude / 2,
      height - bottomLeft + amplitude,
      width / 2,
      height,
    );
    path.quadraticBezierTo(
      width / 2 + amplitude / 2,
      height - bottomLeft + amplitude,
      width - bottomRight,
      height,
    );
    path.quadraticBezierTo(
      width - bottomRight,
      height - bottomLeft + amplitude,
      width,
      height - bottomLeft,
    );
    path.lineTo(width, 0);
    path.quadraticBezierTo(width - topRight + amplitude, 0, width, topRight);
    path.lineTo(0 + topLeft, 0);
    path.quadraticBezierTo(0, topRight - amplitude, 0 + topLeft, 0);
    path.close();

    return path;
  }

  @override
  bool shouldReclip(covariant LiquidGlassClipper oldClipper) =>
      oldClipper.topLeft != topLeft ||
      oldClipper.topRight != topRight ||
      oldClipper.bottomLeft != bottomLeft ||
      oldClipper.bottomRight != bottomRight;
}

/// A soft ambient background made of blurred accent orbs.
///
/// The orbs give the translucent glass surfaces something to refract so the
/// liquid glass effect is visible instead of blending into a flat surface.
class AuroraBackground extends StatelessWidget {
  const AuroraBackground({
    super.key,
    required this.child,
    required this.accent,
    this.intensity = 1,
  });

  final Widget child;
  final Color accent;
  final double intensity;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Latar statis diisolasi dalam RepaintBoundary sendiri. Orb gradien
        // tidak ikut digambar ulang saat kunang-kunang berdenyut atau saat
        // kaca membaca ulang backdrop.
        Positioned.fill(
          child: RepaintBoundary(
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(color: AppColors.black),
                Positioned(
                  top: -170,
                  right: -130,
                  child: _AuroraOrb(
                    size: 390,
                    color: accent.withValues(alpha: 0.30 * intensity),
                  ),
                ),
                Positioned(
                  top: 250,
                  left: -170,
                  child: _AuroraOrb(
                    size: 340,
                    color: AppColors.ambientBlue.withValues(
                      alpha: 0.12 * intensity,
                    ),
                  ),
                ),
                Positioned(
                  bottom: -150,
                  right: -90,
                  child: _AuroraOrb(
                    size: 380,
                    color: accent.withValues(alpha: 0.16 * intensity),
                  ),
                ),
              ],
            ),
          ),
        ),
        // Kunang-kunang yang sama seperti beranda, tersedia di semua halaman
        // yang memakai AuroraBackground agar latar terasa hidup.
        const Positioned.fill(child: FireflyLayer()),
        // Satu layer kaca untuk seluruh isi halaman. Semua `LiquidGlass`
        // otomatis bergabung ke sampel backdrop ini, sehingga halaman dengan
        // banyak panel (pesanan, profil, status) tidak membuat satu salinan
        // layar penuh per panel. Layer berada di luar konten yang bisa
        // di-scroll agar sampelnya tetap stabil saat daftar bergerak.
        lg.LiquidGlassLayer(
          settings: AppGlassTheme.settings(
            context,
            tintAmount: 0.18,
            // Jernih, tetapi dengan tepi 3D (depth) dan refraksi yang
            // menyebar (splay) agar semua panel terasa seperti kaca.
            frost: 0,
            depth: 10,
            splay: 24,
            bevelShadowStrength: 0.02,
          ),
          defaultAppearance: AppGlassTheme.appearance(context, opacity: 0.09),
          child: child,
        ),
      ],
    );
  }
}

class _AuroraOrb extends StatelessWidget {
  const _AuroraOrb({required this.size, required this.color});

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
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
            stops: const [0.0, 1.0],
          ),
        ),
      ),
    );
  }
}

/// Liquid glass surface backed by `liquid_glass_renderer`.
///
/// The public API is unchanged so every existing call site automatically
/// becomes real liquid glass. Internally it uses [lg.LiquidGlass.auto]: when a
/// shared [lg.LiquidGlassLayer] ancestor exists (see [AuroraBackground]) the
/// shape joins that sample; otherwise it creates its own layer. That keeps
/// sibling bubbles cheap while still working in isolated widgets and tests.
class LiquidGlass extends StatelessWidget {
  const LiquidGlass({
    super.key,
    required this.child,
    this.width,
    this.height,
    this.margin,
    this.padding,
    this.borderRadius = 24,
    this.blur = 6,
    this.depth = 9,
    this.splay = 22,
    this.tint,
    this.borderColor,
    this.borderWidth = 1,
    this.borderOpacity = 0.30,
    this.opacity = 0.08,
    this.shadow = true,
    this.glowColor,
    this.glowOpacity = 0.22,
    this.sheen = true,
  });

  final Widget child;
  final double? width;
  final double? height;
  final EdgeInsetsGeometry? margin;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;

  /// Legacy blur hint. It now maps to a very light frost; the visible glass
  /// character comes from [depth] and [splay].
  final double blur;

  /// Thickness of the refracting bevel in logical pixels.
  final double depth;

  /// How far the rim pulls the backdrop inward, in logical pixels.
  final double splay;

  final Color? tint;
  final Color? borderColor;
  final double borderWidth;
  final double borderOpacity;
  final double opacity;
  final bool shadow;
  final Color? glowColor;
  final double glowOpacity;
  final bool sheen;

  @override
  Widget build(BuildContext context) {
    final tintColor = tint ?? AppColors.glass;

    // The legacy `opacity` values are small (0.05–0.10). Map them into the
    // renderer's appearance alpha so panels stay readable over photos while
    // still looking translucent. The upper bound leaves room for floating
    // chrome (bottom bars) that needs a little more contrast.
    final appearanceAlpha = (opacity * 1.6 + 0.06).clamp(0.10, 0.42);

    final shadows = <BoxShadow>[
      if (shadow)
        ...AppGlassTheme.shadows(
          context,
          opacity: 0.12,
          blur: borderRadius >= 20 ? 12 : 10,
          offset: const Offset(0, 6),
        ),
      if (glowColor != null)
        BoxShadow(
          color: glowColor!.withValues(alpha: glowOpacity * 0.7),
          blurRadius: 14,
          spreadRadius: 0,
          offset: const Offset(0, 6),
        ),
    ];

    Widget glass = lg.LiquidGlass.auto(
      settings: AppGlassTheme.settings(
        context,
        tintAmount: 0.22,
        // Kaca tetap jernih: frost hanya sisa tipis dari hint `blur` lama,
        // sedangkan karakter kaca datang dari bevel (depth) dan sebaran
        // refraksi (splay).
        frost: (blur * 0.05).clamp(0.0, 0.9),
        depth: depth,
        splay: splay,
      ).copyWith(bevelShadowStrength: 0.02),
      shape: lg.LiquidRoundedSuperellipse(borderRadius: borderRadius),
      appearance: AppGlassTheme.appearance(
        context,
        tint: tintColor,
        opacity: appearanceAlpha,
      ),
      shadows: shadows,
      child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
    );

    if (width != null || height != null) {
      glass = SizedBox(width: width, height: height, child: glass);
    }

    if (margin != null) {
      glass = Padding(padding: margin!, child: glass);
    }

    return glass;
  }
}

/// Backwards-compatible glass container used by the admin screens.
class GlassmorphismContainer extends StatelessWidget {
  GlassmorphismContainer({
    super.key,
    required this.child,
    this.width,
    this.height,
    this.depth = 10.0,
    this.blur = 12.0,
    this.borderColor,
    this.borderWidth = 1.0,
    this.color,
    this.shadowColor,
    this.margin,
    this.padding,
  });

  final Widget child;
  final double? width;
  final double? height;
  final double depth;
  final double blur;
  final Color? borderColor;
  final double borderWidth;
  final Color? color;
  final Color? shadowColor;
  final EdgeInsetsGeometry? margin;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return LiquidGlass(
      width: width,
      height: height,
      margin: margin,
      padding: padding,
      borderRadius: 20,
      blur: blur,
      // Parameter `depth` lama juga dipakai sebagai ketebalan bevel kaca agar
      // panel admin ikut mendapat tepi 3D yang sama.
      depth: depth <= 0 ? 6 : depth.clamp(6.0, 16.0),
      splay: 24,
      tint: color ?? AppColors.card,
      borderColor: borderColor ?? AppColors.border,
      borderWidth: borderWidth,
      shadow: depth > 0,
      glowColor: shadowColor == null || shadowColor == AppColors.black
          ? null
          : shadowColor,
      child: child,
    );
  }
}
