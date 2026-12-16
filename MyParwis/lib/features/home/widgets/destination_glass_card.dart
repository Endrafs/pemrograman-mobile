import 'package:flutter/material.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import '../../../core/theme/liquid_glass_theme.dart';
import '../../../models/bus.dart';

/// A single destination chip made of liquid glass. The icon has a soft accent
/// halo that comes from the same [ColorScheme] as the rest of the card.
class DestinationGlassCard extends StatelessWidget {
  const DestinationGlassCard({
    super.key,
    required this.destination,
    required this.index,
    required this.onTap,
  });

  final Destination destination;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tones = [
      scheme.primary,
      scheme.tertiary,
      Color.lerp(scheme.primary, scheme.tertiary, 0.5) ?? scheme.primary,
      scheme.secondary,
    ];
    final tone = tones[index % tones.length];

    return Semantics(
      button: true,
      label: destination.name,
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 134,
          child: LiquidGlass(
            shape: const LiquidRoundedSuperellipse(borderRadius: 26),
            appearance: AppGlassTheme.appearance(
              context,
              tint: tone,
              opacity: 0.11,
            ),
            shadows: AppGlassTheme.shadows(
              context,
              color: tone,
              opacity: 0.08,
              blur: 9,
              offset: const Offset(0, 5),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 40,
                    height: 40,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                tone.withValues(alpha: 0.42),
                                tone.withValues(alpha: 0),
                              ],
                            ),
                          ),
                          child: const SizedBox.expand(),
                        ),
                        Icon(Icons.place_rounded, size: 21, color: tone),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Text(
                    destination.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: scheme.onSurface,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    destination.additionalPriceLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 9.5,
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
