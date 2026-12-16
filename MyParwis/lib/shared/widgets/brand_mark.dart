import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Application mark.
///
/// When the admin uploads an app logo (Laravel admin panel → Pengaturan
/// Aplikasi), its URL arrives through `AppSettings.logoUrl` and is rendered
/// here. The logo is displayed as-is with [BoxFit.contain] so transparent PNG
/// files keep their transparency instead of sitting on an opaque box.
///
/// When no logo is configured — or the image fails to load — the original
/// gradient bus icon is used as a fallback so the UI never looks broken.
class BrandMark extends StatelessWidget {
  const BrandMark({
    super.key,
    this.size = 48,
    this.showWordmark = false,
    this.wordmarkSize = 22,
    this.logoUrl,
    this.wordmark,
  });

  final double size;
  final bool showWordmark;
  final double wordmarkSize;
  final String? logoUrl;
  final String? wordmark;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = scheme.primary;
    final hasLogo = logoUrl != null && logoUrl!.trim().isNotEmpty;
    final radius = BorderRadius.circular(size * 0.3);

    final mark = Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        // A transparent logo should not get a solid plate behind it. A very
        // light theme surface is only used for the fallback icon.
        gradient: hasLogo
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  accent,
                  Color.lerp(accent, scheme.onPrimary, 0.18) ?? accent,
                ],
              ),
        borderRadius: radius,
        boxShadow: hasLogo
            ? null
            : [
                BoxShadow(
                  color: accent.withValues(alpha: 0.35),
                  blurRadius: size * 0.5,
                  offset: Offset(0, size * 0.15),
                ),
              ],
      ),
      child: hasLogo
          ? CachedNetworkImage(
              imageUrl: logoUrl!,
              fit: BoxFit.contain,
              memCacheWidth: _cacheWidth(context),
              fadeInDuration: const Duration(milliseconds: 180),
              placeholder: (context, value) => _fallbackIcon(scheme, accent),
              errorWidget: (context, value, error) =>
                  _fallbackIcon(scheme, accent),
            )
          : _fallbackIcon(scheme, accent),
    );

    if (!showWordmark) {
      return mark;
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        SizedBox(width: size * 0.28),
        Flexible(
          child: Text(
            wordmark ?? 'MyParwis',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: wordmarkSize,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              color: scheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }

  int? _cacheWidth(BuildContext context) {
    final width = (size * MediaQuery.devicePixelRatioOf(context)).round();
    return width > 0 ? width : null;
  }

  Widget _fallbackIcon(ColorScheme scheme, Color accent) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent,
            Color.lerp(accent, scheme.onPrimary, 0.18) ?? accent,
          ],
        ),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(
        Icons.directions_bus_filled_rounded,
        color: scheme.onPrimary,
        size: size * 0.55,
      ),
    );
  }
}
