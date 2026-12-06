import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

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
    final accent = Theme.of(context).colorScheme.primary;

    return ClipRRect(
      borderRadius: borderRadius,
      child: SizedBox(
        width: width,
        height: height,
        child: (url == null || url!.isEmpty)
            ? _placeholder(accent)
            : CachedNetworkImage(
                imageUrl: url!,
                fit: fit,
                placeholder: (context, value) => _placeholder(accent),
                errorWidget: (context, value, error) => _placeholder(accent),
              ),
      ),
    );
  }

  Widget _placeholder(Color accent) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(AppColors.card, accent, 0.28) ?? AppColors.card,
            AppColors.surface,
          ],
        ),
      ),
      child: Center(
        child: Icon(
          Icons.directions_bus_filled_rounded,
          size: iconSize,
          color: Colors.white.withOpacity(0.55),
        ),
      ),
    );
  }
}
