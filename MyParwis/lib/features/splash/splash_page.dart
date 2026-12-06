import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../shared/widgets/brand_mark.dart';
import '../../state/app_state.dart';

class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final settings = context.select<AppState, String>(
      (state) => state.settings.tagline,
    );

    return Scaffold(
      backgroundColor: AppColors.black,
      body: Stack(
        // Force the SafeArea/Column to fill the whole screen. Without this the
        // Stack shrinks its non-positioned child to the widest text and aligns
        // it to the top-left, which made the splash look off-center on phones.
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -140,
            right: -120,
            child: _Glow(color: accent, size: 360),
          ),
          Positioned(
            bottom: -180,
            left: -140,
            child: _Glow(color: accent, size: 420, opacity: 0.08),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
              child: Column(
                children: [
                  const Spacer(flex: 3),
                  const BrandMark(size: 88),
                  const SizedBox(height: 28),
                  const Text(
                    'MyParwis',
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -1.2,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    settings,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: AppColors.muted,
                    ),
                  ),
                  const Spacer(flex: 4),
                  SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.6,
                      color: accent,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Menyiapkan perjalanan Anda...',
                    style: TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({
    required this.color,
    required this.size,
    this.opacity = 0.16,
  });

  final Color color;
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            color.withOpacity(opacity),
            color.withOpacity(0),
          ],
        ),
      ),
    );
  }
}
