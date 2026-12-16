import 'package:flutter/material.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

/// Theme-aware presets for `liquid_glass_renderer`.
///
/// Every color is derived from the active [ColorScheme]. That keeps the glass
/// in sync with Light mode, Dark mode, and the accent color the user picks in
/// the settings screen. When Impeller/Flutter GPU is unavailable (web, Skia,
/// or an unsupported device) the renderer switches to [FakeGlass] by itself.
class AppGlassTheme {
  const AppGlassTheme._();

  /// Optical settings for a shared glass layer.
  ///
  /// [frost] defaults to `0`, which keeps the glass clear and skips the
  /// renderer's extra blur pass. Pass a small value only on a surface that
  /// really needs a frosted look; glass should read as clear, refracting
  /// material rather than a blurry panel.
  ///
  /// [depth] is the thickness of the refracting bevel in logical pixels. It is
  /// the 3D "depth" of the glass edge: larger values bend a wider rim.
  ///
  /// [splay] is how far the rim pulls the backdrop inward, in logical pixels.
  /// It is the "splay" of the lens: larger values spread the refracted image
  /// further across the edge. Both are applied to every shape on the layer.
  ///
  /// [refractionHeight] and [refractionAmount] are kept as aliases for older
  /// call sites; prefer [depth] and [splay].
  static LiquidGlassSettings settings(
    BuildContext context, {
    double tintAmount = 0.18,
    double? frost,
    double? depth,
    double? splay,
    double? refractionHeight,
    double? refractionAmount,
    double? highlight,
    double? dispersion,
    double? bevelShadowStrength,
    bool clear = false,
  }) {
    final effectiveFrost = (frost ?? 0).clamp(0.0, 2.0);
    final effectiveDepth = (depth ?? refractionHeight ?? 9).clamp(0.0, 28.0);
    final effectiveSplay = (splay ?? refractionAmount ?? 22).clamp(0.0, 90.0);
    final base = clear
        ? LiquidGlassSettings.ios27Clear(
            tintAmount: tintAmount,
            frost: effectiveFrost,
          )
        : LiquidGlassSettings.ios27Regular(
            brightness: Theme.of(context).brightness,
            tintAmount: tintAmount,
            frost: effectiveFrost,
          );

    return base.copyWith(
      refractionHeight: effectiveDepth,
      refractionAmount: effectiveSplay,
      highlight: highlight,
      dispersion: dispersion,
      bevelShadowStrength: bevelShadowStrength,
    );
  }

  /// Wraps an interactive glass surface in the renderer's squash-and-stretch
  /// feedback.
  ///
  /// The effect only runs while the user presses or drags, so it adds no
  /// continuous animation cost. Use it on buttons, capsules, and other glass
  /// controls to make the material feel like a liquid drop instead of a rigid
  /// panel.
  static Widget fluid({
    required Widget child,
    double stretch = 0.14,
    double interactionScale = 1.015,
  }) {
    return LiquidStretch(
      stretch: stretch,
      interactionScale: interactionScale,
      child: child,
    );
  }

  /// Color/material appearance for one shape.
  ///
  /// [tint] defaults to [ColorScheme.surface]. Its alpha controls how strongly
  /// the color mixes with the refracted backdrop.
  static LiquidGlassAppearance appearance(
    BuildContext context, {
    Color? tint,
    double opacity = 0.1,
    double visibility = 1,
    bool clear = false,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final color = (tint ?? scheme.surface).withValues(alpha: opacity);

    return clear
        ? LiquidGlassAppearance.ios27Clear(tint: color, visibility: visibility)
        : LiquidGlassAppearance.ios27Regular(
            brightness: Theme.of(context).brightness,
            tint: color,
            visibility: visibility,
          );
  }

  /// Soft exterior shadow that also follows the active theme.
  ///
  /// Shadows are a real per-shape render cost, so the defaults stay small and
  /// most chrome should keep them disabled.
  static List<BoxShadow> shadows(
    BuildContext context, {
    Color? color,
    double opacity = 0.10,
    double blur = 12,
    Offset offset = const Offset(0, 6),
    double spread = 0,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return [
      BoxShadow(
        color: (color ?? scheme.shadow).withValues(alpha: opacity),
        blurRadius: blur,
        offset: offset,
        spreadRadius: spread,
      ),
    ];
  }
}
