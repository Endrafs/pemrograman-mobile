import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myparwis/core/network/api_client.dart';
import 'package:myparwis/core/network/api_exception.dart';
import 'package:myparwis/services/auth_service.dart';

void main() {
  test('login mengirim form OAuth2 dan membaca access_token JWT', () async {
    late http.Request captured;

    final mock = MockClient((request) async {
      captured = request;
      return http.Response(
        jsonEncode({
          'access_token': 'header.payload.signature',
          'token_type': 'bearer',
          'token': 'header.payload.signature',
          'user': {
            'id': 1,
            'name': 'Pengguna Uji',
            'email': 'user@example.com',
            'role': 'customer',
            'is_active': true,
          },
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });

    final service = AuthService(
      ApiClient(client: mock, baseUrl: 'http://localhost:8000/api'),
    );

    final session = await service.login(
      email: 'user@example.com',
      password: 'password123',
    );

    expect(captured.method, 'POST');
    expect(captured.url.path, '/api/auth/login');
    expect(
      captured.headers['content-type'],
      contains('application/x-www-form-urlencoded'),
    );
    expect(captured.bodyFields['username'], 'user@example.com');
    expect(captured.bodyFields['password'], 'password123');
    expect(session.token, 'header.payload.signature');
    expect(session.user?.email, 'user@example.com');
  });

  test(
    'login jatuh ke /login saat backend lama tidak punya /auth/login',
    () async {
      final paths = <String>[];

      final mock = MockClient((request) async {
        paths.add(request.url.path);
        if (request.url.path == '/api/auth/login') {
          return http.Response(
            jsonEncode({
              'message': 'The route api/auth/login could not be found.',
            }),
            404,
            headers: {'content-type': 'application/json'},
          );
        }
        expect(request.url.path, '/api/login');
        final payload = jsonDecode(request.body) as Map<String, dynamic>;
        expect(payload['email'], 'user@example.com');
        expect(payload['password'], 'password123');
        return http.Response(
          jsonEncode({
            'message': 'Login berhasil.',
            'data': {
              'user': {
                'id': 1,
                'name': 'Pengguna Uji',
                'email': 'user@example.com',
                'role': 'customer',
              },
              'token': '1|sanctum-plain-token',
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final service = AuthService(
        ApiClient(client: mock, baseUrl: 'http://localhost/api'),
      );

      final session = await service.login(
        email: 'user@example.com',
        password: 'password123',
      );

      expect(paths, ['/api/auth/login', '/api/login']);
      expect(session.token, '1|sanctum-plain-token');
      expect(session.user?.email, 'user@example.com');
    },
  );

  test('login Google mengirim ID token ke /auth/google', () async {
    late http.Request captured;

    final mock = MockClient((request) async {
      captured = request;
      return http.Response(
        jsonEncode({
          'message': 'Login Google berhasil.',
          'data': {
            'token': 'header.payload.signature',
            'access_token': 'header.payload.signature',
            'user': {
              'id': 7,
              'name': 'Google User',
              'email': 'google@example.com',
              'role': 'customer',
              'avatar_url': 'https://example.com/avatar.png',
              'is_active': true,
            },
          },
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });

    final service = AuthService(
      ApiClient(client: mock, baseUrl: 'http://localhost:8000/api'),
    );

    final session = await service.googleLogin(idToken: 'google-id-token');

    expect(captured.method, 'POST');
    expect(captured.url.path, '/api/auth/google');
    final payload = jsonDecode(captured.body) as Map<String, dynamic>;
    expect(payload['id_token'], 'google-id-token');
    expect(session.token, 'header.payload.signature');
    expect(session.user?.email, 'google@example.com');
    expect(session.user?.photoUrl, 'https://example.com/avatar.png');
  });

  test(
    'login Google memberi pesan jelas bila backend belum mendukung',
    () async {
      final service = AuthService(
        ApiClient(
          baseUrl: 'http://localhost/api',
          client: MockClient((request) async {
            expect(request.url.path, '/api/auth/google');
            return http.Response(
              jsonEncode({
                'message': 'The route api/auth/google could not be found.',
              }),
              404,
              headers: {'content-type': 'application/json'},
            );
          }),
        ),
      );

      await expectLater(
        service.googleLogin(idToken: 'google-id-token'),
        throwsA(
          isA<ApiException>()
              .having((error) => error.statusCode, 'statusCode', 404)
              .having(
                (error) => error.message,
                'message',
                contains('backend FastAPI'),
              ),
        ),
      );
    },
  );

  test('me membaca profil dari envelope data', () async {
    final service = AuthService(
      ApiClient(
        baseUrl: 'http://localhost:8000/api',
        client: MockClient((request) async {
          expect(request.url.path, '/api/users/me');
          expect(
            request.headers['authorization'],
            'Bearer token.jwt.signature',
          );
          return http.Response(
            jsonEncode({
              'data': {
                'id': 2,
                'name': 'Admin',
                'email': 'admin@example.com',
                'role': 'admin',
                'is_active': true,
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      )..token = 'token.jwt.signature',
    );

    final user = await service.me();
    expect(user.name, 'Admin');
    expect(user.isAdmin, isTrue);
  });

  test('updateAvatar mengirim multipart dan membaca foto baru', () async {
    late http.Request captured;

    final service = AuthService(
      ApiClient(
        baseUrl: 'http://localhost:8000/api',
        client: MockClient((request) async {
          captured = request;
          return http.Response(
            jsonEncode({
              'message': 'Foto profil diperbarui.',
              'data': {
                'id': 3,
                'name': 'Foto User',
                'email': 'foto@example.com',
                'role': 'customer',
                'avatar_url': 'http://localhost:8000/storage/avatars/abc.png',
                'is_active': true,
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      )..token = 'token.jwt.signature',
    );

    final user = await service.updateAvatar(
      bytes: [137, 80, 78, 71],
      fileName: 'profil.png',
    );

    expect(captured.method, 'POST');
    expect(captured.url.path, '/api/users/me/avatar');
    expect(captured.headers['content-type'], contains('multipart/form-data'));
    expect(captured.headers['authorization'], 'Bearer token.jwt.signature');
    expect(user.photoUrl, 'http://localhost:8000/storage/avatars/abc.png');
  });

  test('deleteAvatar menghapus foto dan mengosongkan avatar_url', () async {
    late http.Request captured;

    final service = AuthService(
      ApiClient(
        baseUrl: 'http://localhost:8000/api',
        client: MockClient((request) async {
          captured = request;
          return http.Response(
            jsonEncode({
              'message': 'Foto profil dihapus.',
              'data': {
                'id': 4,
                'name': 'Tanpa Foto',
                'email': 'nofoto@example.com',
                'role': 'customer',
                'avatar_url': null,
                'is_active': true,
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      )..token = 'token.jwt.signature',
    );

    final user = await service.deleteAvatar();

    expect(captured.method, 'DELETE');
    expect(captured.url.path, '/api/users/me/avatar');
    expect(user.photoUrl, isNull);
  });
}
