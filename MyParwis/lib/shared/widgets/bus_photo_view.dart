import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

class BusPhotoView extends StatelessWidget {
  const BusPhotoView({
    super.key,
    required this.url,
    this.width = double.infinity,
    this.height = 180,
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
    this.fit = BoxFit.cover,
    this.iconSize = 52,
  });

  final String? url;
  final double width;
  final double height;
  final BorderRadius borderRadius;
  final BoxFit fit;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Decode only as many pixels as the card can show. This keeps memory and
    // decode time low without changing the rendered layout.
    final logicalWidth = width.isFinite
        ? width
        : MediaQuery.sizeOf(context).width;
    final cacheWidth = (logicalWidth * MediaQuery.devicePixelRatioOf(context))
        .round();

    return ClipRRect(
      borderRadius: borderRadius,
      child: SizedBox(
        width: width,
        height: height,
        child: (url == null || url!.isEmpty)
            ? _placeholder(scheme)
            : CachedNetworkImage(
                imageUrl: url!,
                fit: fit,
                memCacheWidth: cacheWidth > 0 ? cacheWidth : null,
                placeholder: (context, value) => _placeholder(scheme),
                errorWidget: (context, value, error) => _placeholder(scheme),
              ),
      ),
    );
  }

  Widget _placeholder(ColorScheme scheme) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(scheme.surfaceContainerHigh, scheme.primary, 0.28) ??
                scheme.surfaceContainerHigh,
            scheme.surface,
          ],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.directions_bus_filled_rounded,
          size: iconSize,
          color: scheme.onSurface.withValues(alpha: 0.55),
        ),
      ),
    );
  }
}
