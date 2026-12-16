import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Avatar bulat untuk akun pengguna.
///
/// Menampilkan foto dari `avatar_url` (termasuk foto profil Google) dan jatuh
/// kembali ke inisial nama bila foto belum ada atau gagal dimuat. Ukuran
/// decode dibatasi ke ukuran tampil agar hemat memori di daftar/beranda.
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.name,
    this.url,
    this.size = 48,
    this.background,
    this.foreground,
    this.borderColor,
    this.borderWidth = 0,
    this.textStyle,
  });

  final String name;
  final String? url;
  final double size;
  final Color? background;
  final Color? foreground;
  final Color? borderColor;
  final double borderWidth;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final photo = url?.trim();
    final hasPhoto = photo != null && photo.isNotEmpty;
    final cacheWidth = (size * MediaQuery.devicePixelRatioOf(context)).round();

    final fallback = _Initials(
      name: name,
      size: size,
      background: background ?? scheme.primary.withValues(alpha: 0.18),
      foreground: foreground ?? scheme.primary,
      textStyle: textStyle,
    );

    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: background ?? scheme.surfaceContainerHigh,
        border: borderWidth > 0
            ? Border.all(
                color: borderColor ?? scheme.outlineVariant,
                width: borderWidth,
              )
            : null,
      ),
      child: hasPhoto
          ? CachedNetworkImage(
              imageUrl: photo,
              fit: BoxFit.cover,
              memCacheWidth: cacheWidth > 0 ? cacheWidth : null,
              fadeInDuration: const Duration(milliseconds: 160),
              placeholder: (context, value) => fallback,
              errorWidget: (context, value, error) => fallback,
            )
          : fallback,
    );
  }
}

class _Initials extends StatelessWidget {
  const _Initials({
    required this.name,
    required this.size,
    required this.background,
    required this.foreground,
    this.textStyle,
  });

  final String name;
  final double size;
  final Color background;
  final Color foreground;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    final initial = trimmed.isEmpty ? '?' : trimmed[0].toUpperCase();

    return ColoredBox(
      color: background,
      child: Center(
        child: Text(
          initial,
          style:
              textStyle?.copyWith(color: foreground) ??
              TextStyle(
                color: foreground,
                fontSize: size * 0.38,
                fontWeight: FontWeight.w800,
                height: 1,
              ),
        ),
      ),
    );
  }
}
