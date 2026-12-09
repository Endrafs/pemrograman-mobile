import 'package:flutter/material.dart';

class BankInfo {
  const BankInfo({this.name, this.accountNumber, this.accountName});

  final String? name;
  final String? accountNumber;
  final String? accountName;

  bool get isEmpty =>
      (name == null || name!.isEmpty) &&
      (accountNumber == null || accountNumber!.isEmpty);

  factory BankInfo.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const BankInfo();
    }
    return BankInfo(
      name: json['name']?.toString(),
      accountNumber: json['account_number']?.toString(),
      accountName: json['account_name']?.toString(),
    );
  }
}

class AppSettings {
  const AppSettings({
    required this.companyName,
    required this.tagline,
    required this.description,
    required this.accentHex,
    required this.dpPercentage,
    required this.bank,
    this.logoUrl,
    this.heroUrl,
    this.whatsapp,
    this.instagram,
    this.address,
  });

  final String companyName;
  final String tagline;
  final String description;
  final String accentHex;
  final int dpPercentage;
  final BankInfo bank;
  final String? logoUrl;
  final String? heroUrl;
  final String? whatsapp;
  final String? instagram;
  final String? address;

  static const String defaultAccentHex = '#7C3AED';

  Color get accent => colorFromHex(accentHex);

  /// Mengubah `#RRGGBB` / `#AARRGGBB` menjadi [Color]. Nilai yang tidak valid
  /// dikembalikan ke aksen bawaan agar tema tidak pernah crash.
  static Color colorFromHex(
    String hex, {
    Color fallback = const Color(0xFF7C3AED),
  }) {
    final cleaned = hex.replaceAll('#', '').trim();
    final value = int.tryParse(cleaned, radix: 16);
    if (value == null) {
      return fallback;
    }
    if (cleaned.length == 6) {
      return Color(0xFF000000 | value);
    }
    if (cleaned.length == 8) {
      return Color(value);
    }
    return fallback;
  }

  static bool isValidHex(String hex) {
    final cleaned = hex.replaceAll('#', '').trim();
    return RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(cleaned);
  }

  static const AppSettings fallback = AppSettings(
    companyName: 'MyParwis',
    tagline: 'Sewa Bus Pariwisata Nyaman & Terpercaya',
    description: 'MyParwis menyediakan armada bus pariwisata berkualitas dengan fasilitas modern.',
    accentHex: defaultAccentHex,
    dpPercentage: 50,
    bank: BankInfo(
      name: 'Bank Mandiri',
      accountNumber: '1234567890',
      accountName: 'MyParwis',
    ),
    whatsapp: '081234567890',
    instagram: 'myparwis',
    address: 'Indonesia',
  );

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      companyName: _string(json['company_name'], fallback.companyName),
      tagline: _string(json['tagline'], fallback.tagline),
      description: _string(json['description'], fallback.description),
      accentHex: _string(json['accent_color'], defaultAccentHex),
      dpPercentage: (json['dp_percentage'] as num?)?.toInt() ?? 50,
      bank: BankInfo.fromJson(
        json['bank'] is Map<String, dynamic>
            ? json['bank'] as Map<String, dynamic>
            : null,
      ),
      logoUrl: _nullableString(json['logo_url']),
      heroUrl: _nullableString(json['hero_url']),
      whatsapp: _nullableString(json['whatsapp']),
      instagram: _nullableString(json['instagram']),
      address: _nullableString(json['address']),
    );
  }

  static String _string(dynamic value, String fallbackValue) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? fallbackValue : text;
  }

  static String? _nullableString(dynamic value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? null : text;
  }
}
