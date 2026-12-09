import 'package:flutter/material.dart';

/// Palet warna aplikasi yang sadar mode terang/gelap.
///
/// Nilai warna dibaca lewat getter agar seluruh widget yang sudah memakai
/// `AppColors.*` otomatis mengikuti tema aktif. [useBrightness] dipanggil
/// sekali oleh `MaterialApp` setiap kali tema berubah.
class AppColors {
  AppColors._();

  static Brightness _brightness = Brightness.dark;

  static Brightness get brightness => _brightness;

  static bool get isDark => _brightness == Brightness.dark;

  static void useBrightness(Brightness brightness) {
    _brightness = brightness;
  }

  // Latar & permukaan.
  static Color get black =>
      isDark ? const Color(0xFF000000) : const Color(0xFFF4F6FB);
  static Color get surface =>
      isDark ? const Color(0xFF0E0E12) : const Color(0xFFFFFFFF);
  static Color get card =>
      isDark ? const Color(0xFF15151C) : const Color(0xFFFFFFFF);
  static Color get cardAlt =>
      isDark ? const Color(0xFF1C1C25) : const Color(0xFFEEF2F7);
  static Color get border =>
      isDark ? const Color(0xFF26262F) : const Color(0xFFE2E8F0);
  static Color get text =>
      isDark ? const Color(0xFFF5F5F7) : const Color(0xFF0F172A);
  static Color get muted =>
      isDark ? const Color(0xFF9CA3AF) : const Color(0xFF64748B);

  // Aksen.
  static Color get violet =>
      isDark ? const Color(0xFF7C3AED) : const Color(0xFF6D28D9);
  static Color get violetLight =>
      isDark ? const Color(0xFFA78BFA) : const Color(0xFF7C3AED);
  static Color get success =>
      isDark ? const Color(0xFF22C55E) : const Color(0xFF15803D);
  static Color get warning =>
      isDark ? const Color(0xFFF59E0B) : const Color(0xFFB45309);
  static Color get danger =>
      isDark ? const Color(0xFFEF4444) : const Color(0xFFDC2626);
  static Color get info =>
      isDark ? const Color(0xFF0284C7) : const Color(0xFF0369A1);

  // Token liquid glass.
  static Color get glass =>
      isDark ? const Color(0xFF14141B) : const Color(0xFFFFFFFF);
  static Color get glassBorder =>
      isDark ? const Color(0x33FFFFFF) : const Color(0x1F0F172A);
  static Color get glassHighlight =>
      isDark ? const Color(0x1FFFFFFF) : const Color(0x140F172A);
  static Color get glassShadow =>
      isDark ? const Color(0x99000000) : const Color(0x260F172A);
  static Color get ambientBlue =>
      isDark ? const Color(0xFF0EA5E9) : const Color(0xFF38BDF8);

  /// Warna teks/ikon di atas permukaan beraksen (tombol utama).
  static const Color onAccent = Color(0xFFFFFFFF);
}
