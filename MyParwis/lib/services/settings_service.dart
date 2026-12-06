import '../core/network/api_client.dart';
import '../models/app_settings.dart';

class SettingsService {
  SettingsService(this._client);

  final ApiClient _client;

  Future<AppSettings> fetch({Duration? timeout}) async {
    final json = await _client.get('/settings', timeout: timeout);
    final data = json['data'];
    if (data is Map<String, dynamic>) {
      return AppSettings.fromJson(data);
    }
    return AppSettings.fallback;
  }
}
