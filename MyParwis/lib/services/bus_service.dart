import '../core/network/api_client.dart';
import '../models/bus.dart';

class BusService {
  BusService(this._client);

  final ApiClient _client;

  Future<List<Bus>> fetchBuses({
    String? search,
    String? category,
  }) async {
    final json = await _client.get(
      '/buses',
      query: {
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (category != null && category.isNotEmpty) 'category': category,
      },
    );

    return _list(json).map(Bus.fromJson).toList();
  }

  Future<Bus> fetchBus(int id) async {
    final json = await _client.get('/buses/$id');
    final data = json['data'];
    if (data is Map<String, dynamic>) {
      return Bus.fromJson(data);
    }
    throw StateError('Data armada tidak ditemukan.');
  }

  Future<List<Destination>> fetchDestinations() async {
    final json = await _client.get('/destinations');
    return _list(json).map(Destination.fromJson).toList();
  }

  List<Map<String, dynamic>> _list(Map<String, dynamic> json) {
    final data = json['data'];
    if (data is List) {
      return data.whereType<Map<String, dynamic>>().toList();
    }
    return const [];
  }
}
