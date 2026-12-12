import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/config/app_config.dart';

/// Hasil pemeriksaan status server MyParwis.
///
/// [apiOnline] menandakan apakah API merespons (apa pun kode HTTP-nya),
/// sedangkan [databaseOnline] hanya `true` bila API membalas `200` dan
/// database benar-benar terhubung. Pemisahan ini memungkinkan halaman status
/// membedakan "API mati" dari "API hidup tetapi database mati" (HTTP 503).
class StatusServer {
  const StatusServer({
    required this.apiOnline,
    required this.databaseOnline,
    this.statusCode,
    this.mysqlVersion,
    this.waktuServer,
    this.midtransMode,
    this.midtransConfigured = false,
    this.midtransClientConfigured = false,
    this.latencyMs,
    this.message,
    this.baseUrl,
  });

  final bool apiOnline;
  final bool databaseOnline;
  final int? statusCode;
  final String? mysqlVersion;
  final String? waktuServer;
  final String? midtransMode;
  final bool midtransConfigured;
  final bool midtransClientConfigured;
  final int? latencyMs;
  final String? message;
  final String? baseUrl;

  /// Status akhir yang ringkas untuk ditampilkan sebagai badge.
  String get label {
    if (!apiOnline) {
      return 'Tidak terhubung';
    }
    if (!databaseOnline) {
      return 'Database bermasalah';
    }
    return 'Normal';
  }
}

/// Memeriksa `/health` pada [baseUrl] (default: alamat server aktif).
///
/// Parameter [client] dipakai oleh unit test (`MockClient`). Bila tidak
/// diberikan, fungsi membuat `http.Client` sendiri lalu menutupnya.
Future<StatusServer> cekServer({
  http.Client? client,
  String? baseUrl,
  Duration? timeout,
}) async {
  final normalized = AppConfig.normalizeBaseUrl(
    baseUrl ?? AppConfig.apiBaseUrl,
  );
  final owned = client == null;
  final httpClient = client ?? http.Client();
  final stopwatch = Stopwatch()..start();

  try {
    final response = await httpClient
        .get(
          Uri.parse('$normalized/health'),
          headers: const {'Accept': 'application/json'},
        )
        .timeout(timeout ?? AppConfig.requestTimeout);
    stopwatch.stop();

    Map<String, dynamic> body = const {};
    if (response.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          body = decoded;
        }
      } catch (_) {
        // Respons bukan JSON (misalnya halaman 404 HTML). Tetap dianggap
        // server merespons, tetapi status database tidak bisa dipastikan.
      }
    }

    final database = body['database']?.toString();
    final status = body['status']?.toString();
    final healthy =
        response.statusCode == 200 && status == 'ok' && database == 'connected';

    return StatusServer(
      apiOnline: true,
      databaseOnline: healthy,
      statusCode: response.statusCode,
      mysqlVersion: body['mysql_version']?.toString(),
      waktuServer: body['waktu_server']?.toString() ?? body['time']?.toString(),
      midtransMode: body['midtrans_mode']?.toString(),
      midtransConfigured: body['midtrans_configured'] == true,
      midtransClientConfigured: body['midtrans_client_configured'] == true,
      latencyMs: stopwatch.elapsedMilliseconds,
      message: _messageFrom(
        body: body,
        statusCode: response.statusCode,
        healthy: healthy,
      ),
      baseUrl: normalized,
    );
  } catch (error) {
    stopwatch.stop();
    return StatusServer(
      apiOnline: false,
      databaseOnline: false,
      latencyMs: stopwatch.elapsedMilliseconds,
      message:
          'Tidak dapat menghubungi $normalized. Pastikan backend berjalan '
          'dan alamat server benar.',
      baseUrl: normalized,
    );
  } finally {
    if (owned) {
      httpClient.close();
    }
  }
}

String? _messageFrom({
  required Map<String, dynamic> body,
  required int statusCode,
  required bool healthy,
}) {
  final serverMessage = body['message']?.toString();
  if (serverMessage != null && serverMessage.isNotEmpty) {
    return serverMessage;
  }
  if (healthy) {
    return null;
  }
  if (statusCode == 503) {
    return 'API aktif, tetapi database tidak dapat dihubungi.';
  }
  if (statusCode >= 200 && statusCode < 300) {
    return 'API merespons, tetapi status database tidak dikenali.';
  }
  return 'Server merespons dengan kode $statusCode.';
}
