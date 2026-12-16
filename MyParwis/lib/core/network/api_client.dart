import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import 'api_exception.dart';

class ApiClient {
  ApiClient({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      baseUrl = AppConfig.normalizeBaseUrl(baseUrl ?? AppConfig.apiBaseUrl);

  final http.Client _client;

  /// Mutable so the login screen can point the app at a different backend
  /// (for example the computer's LAN IP when running on a physical phone).
  String baseUrl;

  String? token;

  String get _connectionMessage {
    return 'Tidak dapat terhubung ke server MyParwis ($baseUrl). '
        'Pastikan backend sudah berjalan dan alamat server benar.';
  }

  String get _timeoutMessage {
    return 'Koneksi terlalu lama ke $baseUrl. '
        'Untuk HP fisik: aktifkan USB/adb reverse atau ubah alamat server.';
  }

  Map<String, String> get _headers {
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token != null && token!.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
    Duration? timeout,
  }) async {
    try {
      final response = await _client
          .get(_uri(path, query), headers: _headers)
          .timeout(timeout ?? AppConfig.requestTimeout);
      return _decode(response);
    } on TimeoutException {
      throw ApiException(message: _timeoutMessage);
    } on http.ClientException {
      throw ApiException(message: _connectionMessage);
    }
  }

  /// Quickly checks whether [baseUrl] exposes a healthy MyParwis backend.
  /// Used once at startup to choose between USB and emulator addresses without
  /// blocking the splash screen for the full request timeout.
  static Future<bool> canReach(
    String baseUrl, {
    Duration timeout = AppConfig.detectionTimeout,
  }) async {
    final client = http.Client();
    try {
      final normalized = AppConfig.normalizeBaseUrl(baseUrl);
      final response = await client
          .get(Uri.parse('$normalized/health'))
          .timeout(timeout);
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (_) {
      return false;
    } finally {
      client.close();
    }
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    try {
      final response = await _client
          .post(
            _uri(path),
            headers: _headers,
            body: jsonEncode(body ?? const {}),
          )
          .timeout(AppConfig.requestTimeout);
      return _decode(response);
    } on TimeoutException {
      throw ApiException(message: _timeoutMessage);
    } on http.ClientException {
      throw ApiException(message: _connectionMessage);
    }
  }

  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    try {
      final response = await _client
          .put(
            _uri(path),
            headers: _headers,
            body: jsonEncode(body ?? const {}),
          )
          .timeout(AppConfig.requestTimeout);
      return _decode(response);
    } on TimeoutException {
      throw ApiException(message: _timeoutMessage);
    } on http.ClientException {
      throw ApiException(message: _connectionMessage);
    }
  }

  /// Kirim body `application/x-www-form-urlencoded`.
  ///
  /// Endpoint `POST /auth/login` memakai `OAuth2PasswordRequestForm`
  /// (pertemuan 10), jadi field dikirim sebagai form, bukan JSON.
  Future<Map<String, dynamic>> postForm(
    String path, {
    Map<String, String> fields = const {},
    Duration? timeout,
  }) async {
    try {
      final response = await _client
          .post(
            _uri(path),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/x-www-form-urlencoded',
              if (token != null && token!.isNotEmpty)
                'Authorization': 'Bearer $token',
            },
            body: fields,
          )
          .timeout(timeout ?? AppConfig.requestTimeout);
      return _decode(response);
    } on TimeoutException {
      throw ApiException(message: _timeoutMessage);
    } on http.ClientException {
      throw ApiException(message: _connectionMessage);
    }
  }

  Future<Map<String, dynamic>> delete(String path) async {
    try {
      final response = await _client
          .delete(_uri(path), headers: _headers)
          .timeout(AppConfig.requestTimeout);
      return _decode(response);
    } on TimeoutException {
      throw ApiException(message: _timeoutMessage);
    } on http.ClientException {
      throw ApiException(message: _connectionMessage);
    }
  }

  Future<Map<String, dynamic>> postMultipart(
    String path, {
    Map<String, String> fields = const {},
    required String fileField,
    required String fileName,
    required List<int> fileBytes,
  }) async {
    try {
      final request = http.MultipartRequest('POST', _uri(path))
        ..headers.addAll({
          'Accept': 'application/json',
          if (token != null && token!.isNotEmpty)
            'Authorization': 'Bearer $token',
        })
        ..fields.addAll(fields)
        ..files.add(
          http.MultipartFile.fromBytes(
            fileField,
            fileBytes,
            filename: fileName,
          ),
        );

      final streamed = await _client
          .send(request)
          .timeout(AppConfig.requestTimeout);
      final response = await http.Response.fromStream(streamed);
      return _decode(response);
    } on TimeoutException {
      throw ApiException(message: _timeoutMessage);
    } on http.ClientException {
      throw ApiException(message: _connectionMessage);
    }
  }

  Uri _uri(String path, [Map<String, String>? query]) {
    final normalized = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$baseUrl$normalized').replace(queryParameters: query);
  }

  Map<String, dynamic> _decode(http.Response response) {
    final raw = response.body.isEmpty ? '{}' : response.body;
    dynamic decoded;

    try {
      decoded = jsonDecode(raw);
    } catch (_) {
      throw ApiException(
        message: 'Respons server tidak valid.',
        statusCode: response.statusCode,
      );
    }

    final data = decoded is Map<String, dynamic>
        ? decoded
        : <String, dynamic>{'data': decoded};

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data;
    }

    final errors = data['errors'];
    final validation = errors is Map<String, dynamic>
        ? errors
        : <String, dynamic>{};

    var message = data['message']?.toString();
    if (message == null || message.isEmpty) {
      if (response.statusCode == 401) {
        message = 'Sesi Anda berakhir. Silakan masuk kembali.';
      } else if (response.statusCode == 422) {
        message = 'Data yang dikirim belum lengkap atau tidak valid.';
      } else if (response.statusCode >= 500) {
        message = 'Server sedang mengalami gangguan. Coba beberapa saat lagi.';
      } else {
        message = 'Permintaan tidak dapat diproses.';
      }
    }

    throw ApiException(
      message: message,
      statusCode: response.statusCode,
      errors: validation,
    );
  }
}
