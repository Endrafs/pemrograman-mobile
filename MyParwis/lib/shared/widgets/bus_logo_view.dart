import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Logo PO Bus with a graceful fallback to the PO initials.
///
/// PNG logos are treated as transparent artwork: they are shown almost
/// edge-to-edge with only a hairline inset and no opaque plate behind them, so
/// logos with transparency look clean instead of sitting inside a visible box.
class BusLogoView extends StatelessWidget {
  const BusLogoView({
    super.key,
    required this.name,
    this.url,
    this.size = 40,
    this.radius,
  });

  final String name;
  final String? url;
  final double size;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = scheme.primary;
    final hasLogo = url != null && url!.trim().isNotEmpty;
    final isPng = hasLogo && _isPng(url!);
    final effectiveRadius = radius ?? size * 0.28;
    final cacheWidth = (size * MediaQuery.devicePixelRatioOf(context)).round();

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        // A very light wash keeps light logos readable without turning the
        // PNG into an opaque square.
        color: scheme.surface.withValues(alpha: hasLogo ? 0.10 : 1),
        borderRadius: BorderRadius.circular(effectiveRadius),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.55),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: hasLogo
          ? Padding(
              padding: EdgeInsets.all(size * (isPng ? 0.05 : 0.12)),
              child: CachedNetworkImage(
                imageUrl: url!,
                fit: BoxFit.contain,
                memCacheWidth: cacheWidth > 0 ? cacheWidth : null,
                fadeInDuration: const Duration(milliseconds: 160),
                placeholder: (context, value) => _fallback(scheme),
                errorWidget: (context, value, error) => _fallback(scheme),
              ),
            )
          : _fallback(scheme, accent: accent),
    );
  }

  bool _isPng(String value) {
    final uri = Uri.tryParse(value);
    final path = (uri?.path ?? value).toLowerCase();
    return path.endsWith('.png');
  }

  Widget _fallback(ColorScheme scheme, {Color? accent}) {
    final tone = accent ?? scheme.primary;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(scheme.surfaceContainerHigh, tone, 0.42) ??
                scheme.surfaceContainerHigh,
            scheme.surface,
          ],
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        _initials(name),
        maxLines: 1,
        overflow: TextOverflow.clip,
        style: TextStyle(
          color: scheme.onSurface,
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
