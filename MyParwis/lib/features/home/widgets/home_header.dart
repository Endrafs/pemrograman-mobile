import 'package:flutter/material.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import '../../../core/theme/liquid_glass_theme.dart';
import '../../../models/app_settings.dart';
import '../../../shared/widgets/brand_mark.dart';
import '../../../shared/widgets/user_avatar.dart';

/// Header, greeting, and search field. The profile orb and the search capsule
/// are real liquid glass surfaces that share one backdrop sample.
class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.settings,
    required this.initial,
    required this.firstName,
    required this.onSearch,
    this.avatarUrl,
    this.onProfileTap,
  });

  final AppSettings settings;
  final String initial;
  final String firstName;
  final String? avatarUrl;
  final VoidCallback onSearch;
  final VoidCallback? onProfileTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            BrandMark(size: 42, logoUrl: settings.logoUrl),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    settings.companyName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: scheme.onSurface,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    'PO Bus pariwisata terpercaya',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 10.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            _ProfileOrb(
              initial: initial,
              avatarUrl: avatarUrl,
              onTap: onProfileTap,
            ),
          ],
        ),
        const SizedBox(height: 26),
        Text(
          'Halo, $firstName',
          style: TextStyle(
            color: scheme.onSurfaceVariant,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Mau liburan ke mana hari ini?',
          style: TextStyle(
            color: scheme.onSurface,
            fontSize: 23,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.7,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 18),
        Semantics(
          button: true,
          label: 'Cari PO Bus',
          child: GestureDetector(
            onTap: onSearch,
            child: AppGlassTheme.fluid(
              stretch: 0.16,
              interactionScale: 1.015,
              child: LiquidGlass(
                shape: const LiquidRoundedSuperellipse(borderRadius: 22),
                appearance: AppGlassTheme.appearance(context, opacity: 0.13),
                shadows: AppGlassTheme.shadows(
                  context,
                  opacity: 0.10,
                  blur: 12,
                  offset: const Offset(0, 6),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 15,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.search_rounded,
                        size: 20,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Cari PO Bus',
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      Icon(Icons.tune_rounded, size: 18, color: scheme.primary),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ProfileOrb extends StatelessWidget {
  const _ProfileOrb({required this.initial, this.avatarUrl, this.onTap});

  final String initial;
  final String? avatarUrl;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Semantics(
      button: onTap != null,
      label: 'Profil',
      child: GestureDetector(
        onTap: onTap,
        child: AppGlassTheme.fluid(
          stretch: 0.12,
          interactionScale: 0.94,
          child: LiquidGlass(
            shape: const LiquidOval(),
            appearance: AppGlassTheme.appearance(
              context,
              tint: scheme.primary,
              opacity: 0.16,
            ),
            shadows: AppGlassTheme.shadows(
              context,
              color: scheme.primary,
              opacity: 0.10,
              blur: 10,
              offset: const Offset(0, 4),
            ),
            child: SizedBox(
              width: 46,
              height: 46,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: UserAvatar(
                  name: initial,
                  url: avatarUrl,
                  size: 38,
                  background: scheme.primary.withValues(alpha: 0.20),
                  foreground: scheme.primary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
