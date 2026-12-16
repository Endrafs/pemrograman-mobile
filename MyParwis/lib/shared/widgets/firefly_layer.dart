import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable, listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// A lightweight, theme-coloured firefly field for page backgrounds.
///
/// The layer paints a handful of slowly drifting glowing dots with a
/// [CustomPainter] instead of one widget per particle. It only schedules a
/// repaint about 10 times per second, runs inside a [RepaintBoundary], and is
/// muted automatically by [TickerMode] when its page is offscreen. When the
/// platform asks for reduced motion the fireflies stay visible but still.
class FireflyLayer extends StatefulWidget {
  const FireflyLayer({super.key, this.particleCount = 8, this.colorSeed = 0});

  /// Keep this small: every firefly is another glow drawn behind the glass.
  final int particleCount;

  /// Changes the generated layout without changing the random seed globally.
  final int colorSeed;

  @override
  State<FireflyLayer> createState() => _FireflyLayerState();
}

class _FireflyLayerState extends State<FireflyLayer>
    with SingleTickerProviderStateMixin {
  // 100 ms (~10 fps) is plenty for a soft background ambience and leaves the
  // frame budget to the scrolling lists. The dots move slowly, so a higher
  // rate is not visible.
  static const Duration _frameInterval = Duration(milliseconds: 100);
  static const int _maxStepMicros = 100000;

  late final Ticker _ticker;
  final ValueNotifier<double> _clock = ValueNotifier<double>(0);
  late List<_Firefly> _fireflies;
  Duration _lastElapsed = Duration.zero;
  Duration _accumulated = Duration.zero;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _fireflies = _buildFireflies(widget.particleCount, widget.colorSeed);
    _ticker = createTicker(_onTick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      if (_ticker.isActive) {
        _ticker.stop();
      }
      _clock.value = 0.65;
    } else if (!_ticker.isActive) {
      _lastElapsed = Duration.zero;
      _accumulated = Duration.zero;
      _ticker.start();
    }
  }

  @override
  void didUpdateWidget(covariant FireflyLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.particleCount != widget.particleCount ||
        oldWidget.colorSeed != widget.colorSeed) {
      _fireflies = _buildFireflies(widget.particleCount, widget.colorSeed);
    }
  }

  void _onTick(Duration elapsed) {
    final step = elapsed - _lastElapsed;
    _lastElapsed = elapsed;
    if (step <= Duration.zero) {
      return;
    }

    // A muted ticker (offscreen page) or a backgrounded app can deliver a
    // large jump. Clamp it so the fireflies do not teleport when the page
    // becomes visible again.
    _accumulated += Duration(
      microseconds: math.min(step.inMicroseconds, _maxStepMicros),
    );
    if (_accumulated < _frameInterval) {
      return;
    }

    _clock.value +=
        _accumulated.inMicroseconds / Duration.microsecondsPerSecond;
    _accumulated = Duration.zero;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = [scheme.primary, scheme.tertiary, scheme.secondary];

    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _FireflyPainter(
            clock: _clock,
            fireflies: _fireflies,
            colors: colors,
            still: _reduceMotion,
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _Firefly {
  const _Firefly({
    required this.x,
    required this.y,
    required this.radius,
    required this.phase,
    required this.driftX,
    required this.driftY,
    required this.driftSpeed,
    required this.blinkSpeed,
    required this.opacity,
    required this.colorIndex,
  });

  final double x;
  final double y;
  final double radius;
  final double phase;
  final double driftX;
  final double driftY;
  final double driftSpeed;
  final double blinkSpeed;
  final double opacity;
  final int colorIndex;
}

List<_Firefly> _buildFireflies(int count, int seed) {
  final random = math.Random(17 + seed);
  return List<_Firefly>.generate(count, (index) {
    return _Firefly(
      x: random.nextDouble(),
      y: random.nextDouble(),
      radius: 1.0 + random.nextDouble() * 1.7,
      phase: random.nextDouble() * math.pi * 2,
      driftX: 0.018 + random.nextDouble() * 0.05,
      driftY: 0.012 + random.nextDouble() * 0.04,
      driftSpeed: 0.1 + random.nextDouble() * 0.16,
      blinkSpeed: 0.5 + random.nextDouble() * 1.1,
      opacity: 0.22 + random.nextDouble() * 0.42,
      colorIndex: index % 3,
    );
  });
}

class _FireflyPainter extends CustomPainter {
  _FireflyPainter({
    required this.clock,
    required this.fireflies,
    required this.colors,
    required this.still,
  }) : super(repaint: clock);

  final ValueListenable<double> clock;
  final List<_Firefly> fireflies;
  final List<Color> colors;
  final bool still;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || fireflies.isEmpty) {
      return;
    }

    final t = still ? 0.0 : clock.value;
    final shortestSide = size.shortestSide;
    // One reusable paint; the resolved color changes per shape. Avoid
    // `MaskFilter.blur`, which is a costly per-particle blur pass on every
    // frame (and one of the main reasons the background could drop frames).
    final paint = Paint()..style = PaintingStyle.fill;

    for (final firefly in fireflies) {
      final x =
          firefly.x * size.width +
          math.sin(t * firefly.driftSpeed + firefly.phase) *
              firefly.driftX *
              shortestSide;
      final y =
          firefly.y * size.height +
          math.cos(t * firefly.driftSpeed * 0.8 + firefly.phase) *
              firefly.driftY *
              size.height;
      final offset = Offset(x, y);

      final blink = still
          ? 0.8
          : 0.55 +
                0.45 * math.sin(t * firefly.blinkSpeed + firefly.phase * 1.7);
      final alpha = (firefly.opacity * blink).clamp(0.0, 1.0);
      final color = colors[firefly.colorIndex % colors.length];

      // Three cheap concentric discs fake a soft glow without a blur pass.
      paint.color = color.withValues(alpha: alpha * 0.10);
      canvas.drawCircle(offset, firefly.radius * 2.4, paint);
      paint.color = color.withValues(alpha: alpha * 0.20);
      canvas.drawCircle(offset, firefly.radius * 1.55, paint);
      paint.color = color.withValues(alpha: alpha);
      canvas.drawCircle(offset, firefly.radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _FireflyPainter oldDelegate) {
    return oldDelegate.still != still ||
        oldDelegate.fireflies != fireflies ||
        !listEquals(oldDelegate.colors, colors);
  }
}
