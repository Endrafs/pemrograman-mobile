import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:myparwis/core/theme/liquid_glass_theme.dart';

void main() {
  testWidgets('depth and splay map onto the renderer lens controls', (
    tester,
  ) async {
    late LiquidGlassSettings settings;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(brightness: Brightness.light),
        home: Builder(
          builder: (context) {
            settings = AppGlassTheme.settings(
              context,
              frost: 0,
              depth: 12,
              splay: 28,
            );
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    // `depth` is the bevel thickness, `splay` is how far the rim samples
    // inward. Keeping this mapping stable keeps every glass surface on the
    // same optical profile.
    expect(settings.refractionHeight, 12);
    expect(settings.refractionAmount, 28);
    expect(settings.frost, 0);
  });

  testWidgets('legacy refraction arguments still work and stay clamped', (
    tester,
  ) async {
    late LiquidGlassSettings settings;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(brightness: Brightness.dark),
        home: Builder(
          builder: (context) {
            settings = AppGlassTheme.settings(
              context,
              refractionHeight: 4,
              refractionAmount: 14,
            );
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(settings.refractionHeight, 4);
    expect(settings.refractionAmount, 14);
    // The default frost is 0: glass stays clear instead of blurring its
    // backdrop.
    expect(settings.frost, 0);
  });

  testWidgets('out-of-range depth and splay are clamped', (tester) async {
    late LiquidGlassSettings settings;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(brightness: Brightness.light),
        home: Builder(
          builder: (context) {
            settings = AppGlassTheme.settings(context, depth: 999, splay: 999);
            return const SizedBox.shrink();
          },
        ),
      ),
    );

    expect(settings.refractionHeight, 28);
    expect(settings.refractionAmount, 90);
  });
}
