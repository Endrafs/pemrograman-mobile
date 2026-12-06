import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Custom clipper for liquid glass effect bottom corners.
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
    path.quadraticBezierTo(
      width - topRight + amplitude,
      0,
      width,
      topRight,
    );
    path.lineTo(0 + topLeft, 0);
    path.quadraticBezierTo(
      0,
      topRight - amplitude,
      0 + topLeft,
      0,
    );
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
/// liquid glass effect is visible instead of blending into pure black.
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
        const ColoredBox(color: AppColors.black),
        Positioned(
          top: -170,
          right: -130,
          child: _AuroraOrb(
            size: 390,
            color: accent.withOpacity(0.30 * intensity),
          ),
        ),
        Positioned(
          top: 250,
          left: -170,
          child: _AuroraOrb(
            size: 340,
            color: AppColors.ambientBlue.withOpacity(0.12 * intensity),
          ),
        ),
        Positioned(
          bottom: -150,
          right: -90,
          child: _AuroraOrb(
            size: 380,
            color: accent.withOpacity(0.16 * intensity),
          ),
        ),
        child,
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
            colors: [
              color,
              color.withOpacity(0),
            ],
            stops: const [0.0, 1.0],
          ),
        ),
      ),
    );
  }
}

/// Liquid glass surface with a real backdrop blur, gradient hairline border,
/// specular sheen, and optional accent glow.
class LiquidGlass extends StatelessWidget {
  const LiquidGlass({
    super.key,
    required this.child,
    this.width,
    this.height,
    this.margin,
    this.padding,
    this.borderRadius = 24,
    this.blur = 22,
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
  final double blur;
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
    final radius = BorderRadius.circular(borderRadius);
    final innerRadius = BorderRadius.circular(
      (borderRadius - borderWidth).clamp(0.0, borderRadius),
    );
    // Keep every part of the glass equally dark. The previous gradient faded
    // to transparent at the edges, which produced a bright rim and a dark
    // "blob" in the middle on real devices (very visible in dark mode).
    final double baseAlpha = (0.76 + opacity).clamp(0.0, 0.92).toDouble();

    return Container(
      width: width,
      height: height,
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          if (shadow)
            const BoxShadow(
              color: AppColors.glassShadow,
              blurRadius: 28,
              offset: Offset(0, 14),
            ),
          if (glowColor != null)
            BoxShadow(
              color: glowColor!.withOpacity(glowOpacity),
              blurRadius: 32,
              spreadRadius: 1,
              offset: const Offset(0, 10),
            ),
        ],
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              (borderColor ?? Colors.white).withOpacity(borderOpacity),
              Colors.white.withOpacity(borderOpacity * 0.16),
              tintColor.withOpacity(borderOpacity * 0.55),
            ],
            stops: const [0.0, 0.42, 1.0],
          ),
        ),
        child: Padding(
          padding: EdgeInsets.all(borderWidth),
          child: ClipRRect(
            borderRadius: innerRadius,
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
              child: Container(
                padding: padding,
                decoration: BoxDecoration(
                  borderRadius: innerRadius,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color.alphaBlend(
                        Colors.white.withOpacity(0.05),
                        tintColor,
                      ).withOpacity(baseAlpha),
                      tintColor.withOpacity(baseAlpha),
                      Color.alphaBlend(
                        Colors.black.withOpacity(0.16),
                        tintColor,
                      ).withOpacity(baseAlpha),
                    ],
                    stops: const [0.0, 0.55, 1.0],
                  ),
                ),
                foregroundDecoration: sheen
                    ? BoxDecoration(
                        borderRadius: innerRadius,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Colors.white.withOpacity(0.07),
                            Colors.transparent,
                            Colors.transparent,
                          ],
                          stops: const [0.0, 0.38, 1.0],
                        ),
                      )
                    : null,
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Backwards-compatible glass container used by the admin screens.
class GlassmorphismContainer extends StatelessWidget {
  const GlassmorphismContainer({
    super.key,
    required this.child,
    this.width,
    this.height,
    this.depth = 10.0,
    this.blur = 20.0,
    this.borderColor = AppColors.border,
    this.borderWidth = 1.0,
    this.color = AppColors.card,
    this.shadowColor = AppColors.black,
    this.margin,
    this.padding,
  });

  final Widget child;
  final double? width;
  final double? height;
  final double depth;
  final double blur;
  final Color borderColor;
  final double borderWidth;
  final Color color;
  final Color shadowColor;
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
      tint: color,
      borderColor: borderColor,
      borderWidth: borderWidth,
      shadow: depth > 0,
      glowColor: shadowColor == AppColors.black ? null : shadowColor,
      child: child,
    );
  }
}
