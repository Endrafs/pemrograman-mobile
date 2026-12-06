import 'app_user.dart';

class AuthSession {
  const AuthSession({
    required this.user,
    required this.token,
  });

  final AppUser user;
  final String token;

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    return AuthSession(
      user: AppUser.fromJson(
        (json['user'] as Map<String, dynamic>?) ?? const {},
      ),
      token: json['token']?.toString() ?? '',
    );
  }
}
