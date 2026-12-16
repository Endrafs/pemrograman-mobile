import 'app_user.dart';

class AuthSession {
  const AuthSession({required this.token, this.user});

  /// Access token JWT (`header.payload.signature`).
  final String token;

  /// Null bila server hanya mengembalikan token (mis. login OAuth2 form);
  /// `AppState` kemudian mengambil profil lewat `GET /users/me`.
  final AppUser? user;

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    final rawUser = json['user'];
    final rawToken = json['access_token'] ?? json['token'];

    return AuthSession(
      token: rawToken?.toString() ?? '',
      user: rawUser is Map<String, dynamic> ? AppUser.fromJson(rawUser) : null,
    );
  }
}
