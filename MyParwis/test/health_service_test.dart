import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myparwis/services/health_service.dart';

void main() {
  const baseUrl = 'http://localhost:8000/api';

  test('healthy server reports API and database online', () async {
    final client = MockClient((request) async {
      expect(request.url.path, endsWith('/health'));
      return http.Response(
        jsonEncode({
          'status': 'ok',
          'app': 'MyParwis API',
          'waktu_server': '2026-12-10T08:00:00+07:00',
          'database': 'connected',
          'mysql_version': '8.4.5',
          'midtrans_mode': 'sandbox',
          'midtrans_configured': true,
          'midtrans_client_configured': true,
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });

    final status = await cekServer(client: client, baseUrl: baseUrl);

    expect(status.apiOnline, isTrue);
    expect(status.databaseOnline, isTrue);
    expect(status.statusCode, 200);
    expect(status.mysqlVersion, '8.4.5');
    expect(status.waktuServer, '2026-12-10T08:00:00+07:00');
    expect(status.midtransMode, 'sandbox');
    expect(status.midtransConfigured, isTrue);
    expect(status.midtransClientConfigured, isTrue);
    expect(status.message, isNull);
    expect(status.label, 'Normal');
    expect(status.latencyMs, isNotNull);
  });

  test('503 keeps the API online but marks the database offline', () async {
    final client = MockClient((_) async {
      return http.Response(
        jsonEncode({
          'status': 'error',
          'database': 'error',
          'message': 'Can\'t connect to MySQL server',
        }),
        503,
        headers: {'content-type': 'application/json'},
      );
    });

    final status = await cekServer(client: client, baseUrl: baseUrl);

    expect(status.apiOnline, isTrue);
    expect(status.databaseOnline, isFalse);
    expect(status.statusCode, 503);
    expect(status.message, 'Can\'t connect to MySQL server');
    expect(status.label, 'Database bermasalah');
  });

  test('missing Midtrans keys are reported as simulation mode', () async {
    final client = MockClient((_) async {
      return http.Response(
        jsonEncode({
          'status': 'ok',
          'database': 'connected',
          'mysql_version': '8.4.5',
          'midtrans_mode': 'simulation',
          'midtrans_configured': false,
          'midtrans_client_configured': false,
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });

    final status = await cekServer(client: client, baseUrl: baseUrl);

    expect(status.databaseOnline, isTrue);
    expect(status.midtransMode, 'simulation');
    expect(status.midtransConfigured, isFalse);
    expect(status.midtransClientConfigured, isFalse);
  });

  test('unexpected status code is treated as an unhealthy response', () async {
    final client = MockClient((_) async {
      return http.Response('not found', 404);
    });

    final status = await cekServer(client: client, baseUrl: baseUrl);

    expect(status.apiOnline, isTrue);
    expect(status.databaseOnline, isFalse);
    expect(status.statusCode, 404);
    expect(status.message, contains('404'));
  });

  test('network failure reports the API as offline', () async {
    final client = MockClient((_) async {
      throw http.ClientException('connection refused');
    });

    final status = await cekServer(client: client, baseUrl: baseUrl);

    expect(status.apiOnline, isFalse);
    expect(status.databaseOnline, isFalse);
    expect(status.message, contains('Tidak dapat menghubungi'));
    expect(status.label, 'Tidak terhubung');
  });
}
