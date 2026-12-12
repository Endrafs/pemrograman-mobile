import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Logo PO Bus dengan fallback inisial saat logo belum diunggah.
class BusLogoView extends StatelessWidget {
  const BusLogoView({
    super.key,
    required this.name,
    this.url,
    this.size = 40,
    this.radius = 12,
  });

  final String name;
  final String? url;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final hasLogo = url != null && url!.trim().isNotEmpty;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.cardAlt,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Colors.white.withOpacity(0.14)),
      ),
      clipBehavior: Clip.antiAlias,
      child: hasLogo
          ? ColoredBox(
              color: Colors.white,
              child: Padding(
                padding: EdgeInsets.all(size * 0.14),
                child: CachedNetworkImage(
                  imageUrl: url!,
                  fit: BoxFit.contain,
                  placeholder: (context, value) => _fallback(accent),
                  errorWidget: (context, value, error) => _fallback(accent),
                ),
              ),
            )
          : _fallback(accent),
    );
  }

  Widget _fallback(Color accent) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(AppColors.card, accent, 0.42) ?? AppColors.card,
            AppColors.surface,
          ],
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        _initials(name),
        maxLines: 1,
        overflow: TextOverflow.clip,
        style: TextStyle(
          color: Colors.white.withOpacity(0.92),
          fontSize: size * 0.34,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
        ),
      ),
    );
  }

  String _initials(String value) {
    final parts = value
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();

    if (parts.isEmpty) {
      return 'PO';
    }
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }

    return '${parts[0].substring(0, 1)}${parts[1].substring(0, 1)}'
        .toUpperCase();
  }
}
