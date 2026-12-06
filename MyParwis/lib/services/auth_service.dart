import '../core/network/api_client.dart';
import '../models/app_user.dart';
import '../models/auth_session.dart';

class AuthService {
  AuthService(this._client);

  final ApiClient _client;

  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    final json = await _client.post(
      '/login',
      body: {
        'email': email,
        'password': password,
        'device_name': 'myparwis-mobile',
      },
    );

    return AuthSession.fromJson(_dataMap(json));
  }

  Future<AuthSession> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String passwordConfirmation,
  }) async {
    final json = await _client.post(
      '/register',
      body: {
        'name': name,
        'email': email,
        'phone': phone,
        'password': password,
        'password_confirmation': passwordConfirmation,
        'device_name': 'myparwis-mobile',
      },
    );

    return AuthSession.fromJson(_dataMap(json));
  }

  Future<AppUser> me({Duration? timeout}) async {
    final json = await _client.get('/me', timeout: timeout);
    return AppUser.fromJson(_dataMap(json));
  }

  Future<void> logout() async {
    await _client.post('/logout');
  }

  Map<String, dynamic> _dataMap(Map<String, dynamic> json) {
    final data = json['data'];
    if (data is Map<String, dynamic>) {
      return data;
    }
    return const {};
  }
}
