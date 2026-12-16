class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.phone,
    this.avatarUrl,
    this.isActive = true,
  });

  final int id;
  final String name;
  final String email;
  final String role;
  final String? phone;
  final String? avatarUrl;

  /// Akun nonaktif ditolak server (HTTP 403) saat mengakses data.
  final bool isActive;

  bool get isAdmin => role == 'admin';

  String get firstName {
    final parts = name.trim().split(RegExp(r'\s+'));
    return parts.isEmpty ? name : parts.first;
  }

  String get initial {
    final trimmed = name.trim();
    return trimmed.isEmpty ? '?' : trimmed[0].toUpperCase();
  }

  /// Foto profil siap pakai; string kosong dianggap tidak ada.
  String? get photoUrl {
    final value = avatarUrl?.trim();
    return value == null || value.isEmpty ? null : value;
  }

  AppUser copyWith({
    String? name,
    String? email,
    String? phone,
    String? avatarUrl,
    bool? isActive,
  }) {
    return AppUser(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role,
      phone: phone ?? this.phone,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      isActive: isActive ?? this.isActive,
    );
  }

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      role: json['role']?.toString() ?? 'customer',
      phone: json['phone']?.toString(),
      avatarUrl: json['avatar_url']?.toString(),
      isActive: json['is_active'] != false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'role': role,
      'phone': phone,
      'avatar_url': avatarUrl,
      'is_active': isActive,
    };
  }
}
