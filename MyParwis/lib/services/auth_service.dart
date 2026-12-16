import '../core/network/api_client.dart';
import '../core/network/api_exception.dart';
import '../models/app_user.dart';
import '../models/auth_session.dart';

class AuthService {
  AuthService(this._client);

  final ApiClient _client;

  /// Pertemuan 10: `/auth/login` menerima form OAuth2 (`username` = email)
  /// dan mengembalikan access token JWT.
  ///
  /// Bila server yang terpasang adalah backend lama (Laravel) atau FastAPI
  /// versi sebelumnya, endpoint `/auth/login` belum ada dan server membalas
  /// 404. Dalam kasus itu login diulang ke `/login` yang tersedia di kedua
  /// backend, sehingga pengguna tidak terjebak pada pesan
  /// "The route api/auth/login could not be found."
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    Map<String, dynamic> json;

    try {
      json = await _client.postForm(
        '/auth/login',
        fields: {'username': email, 'password': password},
      );
    } on ApiException catch (error) {
      if (error.statusCode != 404) {
        rethrow;
      }
      json = await _client.post(
        '/login',
        body: {
          'email': email,
          'password': password,
          'device_name': 'myparwis-mobile',
        },
      );
    }

    return AuthSession.fromJson(_dataMap(json));
  }

  Future<AuthSession> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String passwordConfirmation,
  }) async {
    Map<String, dynamic> json;

    try {
      json = await _client.post(
        '/auth/register',
        body: {
          'name': name,
          'email': email,
          'phone': phone,
          'password': password,
          'password_confirmation': passwordConfirmation,
          'device_name': 'myparwis-mobile',
        },
      );
    } on ApiException catch (error) {
      if (error.statusCode != 404) {
        rethrow;
      }
      json = await _client.post(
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
    }

    return AuthSession.fromJson(_dataMap(json));
  }

  /// Login dengan ID token dari `google_sign_in`.
  ///
  /// Server FastAPI memverifikasi token ke Google lalu mengembalikan JWT
  /// aplikasi. Endpoint ini hanya tersedia pada backend FastAPI; bila server
  /// masih Laravel lama, tampilkan pesan yang menjelaskan cara memperbaikinya.
  Future<AuthSession> googleLogin({required String idToken}) async {
    Map<String, dynamic> json;

    try {
      json = await _client.post(
        '/auth/google',
        body: {'id_token': idToken, 'device_name': 'myparwis-mobile'},
      );
    } on ApiException catch (error) {
      if (error.statusCode != 404) {
        rethrow;
      }
      throw const ApiException(
        message:
            'Login Google membutuhkan backend FastAPI di port 8000. '
            'Ubah alamat server ke http://<host>:8000/api, lalu coba lagi.',
        statusCode: 404,
      );
    }

    return AuthSession.fromJson(_dataMap(json));
  }

  /// Profil milik pengguna yang sedang login (`GET /users/me`).
  Future<AppUser> me({Duration? timeout}) async {
    Map<String, dynamic> json;

    try {
      json = await _client.get('/users/me', timeout: timeout);
    } on ApiException catch (error) {
      if (error.statusCode != 404) {
        rethrow;
      }
      json = await _client.get('/me', timeout: timeout);
    }

    return AppUser.fromJson(_dataMap(json));
  }

  /// Unggah foto profil pengguna. Mengembalikan profil terbaru dengan
  /// `avatar_url` dari server.
  Future<AppUser> updateAvatar({
    required List<int> bytes,
    required String fileName,
  }) async {
    Map<String, dynamic> json;

    try {
      json = await _client.postMultipart(
        '/users/me/avatar',
        fileField: 'avatar',
        fileName: fileName,
        fileBytes: bytes,
      );
    } on ApiException catch (error) {
      if (error.statusCode != 404) {
        rethrow;
      }
      throw const ApiException(
        message:
            'Unggah foto membutuhkan backend FastAPI di port 8000. '
            'Ubah alamat server lalu coba lagi.',
        statusCode: 404,
      );
    }

    return AppUser.fromJson(_dataMap(json));
  }

  /// Hapus foto profil di server.
  Future<AppUser> deleteAvatar() async {
    Map<String, dynamic> json;

    try {
      json = await _client.delete('/users/me/avatar');
    } on ApiException catch (error) {
      if (error.statusCode != 404) {
        rethrow;
      }
      throw const ApiException(
        message:
            'Hapus foto membutuhkan backend FastAPI di port 8000. '
            'Ubah alamat server lalu coba lagi.',
        statusCode: 404,
      );
    }

    return AppUser.fromJson(_dataMap(json));
  }

  Future<void> logout() async {
    try {
      await _client.post('/auth/logout');
    } on ApiException catch (error) {
      if (error.statusCode != 404) {
        rethrow;
      }
      await _client.post('/logout');
    }
  }

  /// `{message, data: {...}}` dibuka; respons datar (login OAuth2)
  /// dikembalikan apa adanya.
  Map<String, dynamic> _dataMap(Map<String, dynamic> json) {
    final data = json['data'];
    if (data is Map<String, dynamic>) {
      return data;
    }
    if (json.containsKey('data') && data == null) {
      return const {};
    }
    return json;
  }
}
