import '../core/network/api_client.dart';
import '../models/admin.dart';
import '../models/booking.dart';
import '../models/bus.dart';

class AdminService {
  AdminService(this._client);

  final ApiClient _client;

  Future<AdminDashboard> fetchDashboard() async {
    final json = await _client.get('/admin/dashboard');
    return AdminDashboard.fromJson(_dataMap(json));
  }

  Future<List<Booking>> fetchBookings({String? status, String? search}) async {
    final json = await _client.get(
      '/admin/bookings',
      query: {
        if (status != null && status.isNotEmpty) 'status': status,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
    );

    return _list(json).map(Booking.fromJson).toList();
  }

  Future<Booking> fetchBooking(String code) async {
    final json = await _client.get('/admin/bookings/$code');
    return Booking.fromJson(_dataMap(json));
  }

  Future<Booking> confirmBooking(String code) async {
    final json = await _client.post('/admin/bookings/$code/confirm');
    return Booking.fromJson(_dataMap(json));
  }

  Future<Booking> startTrip(String code) async {
    final json = await _client.post('/admin/bookings/$code/start-trip');
    return Booking.fromJson(_dataMap(json));
  }

  Future<Booking> completeBooking(String code) async {
    final json = await _client.post('/admin/bookings/$code/complete');
    return Booking.fromJson(_dataMap(json));
  }

  Future<Booking> cancelBooking(String code, {String? note}) async {
    final json = await _client.post(
      '/admin/bookings/$code/cancel',
      body: {if (note != null && note.trim().isNotEmpty) 'note': note.trim()},
    );
    return Booking.fromJson(_dataMap(json));
  }

  Future<List<AdminPayment>> fetchPayments({
    String? status,
    String? type,
    String? search,
  }) async {
    final json = await _client.get(
      '/admin/payments',
      query: {
        if (status != null && status.isNotEmpty) 'status': status,
        if (type != null && type.isNotEmpty) 'type': type,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
    );

    return _list(json).map(AdminPayment.fromJson).toList();
  }

  Future<AdminPayment> approvePayment(int id) async {
    final json = await _client.post('/admin/payments/$id/approve');
    return AdminPayment.fromJson(_dataMap(json));
  }

  Future<AdminPayment> rejectPayment(int id, String note) async {
    final json = await _client.post(
      '/admin/payments/$id/reject',
      body: {'note': note.trim()},
    );
    return AdminPayment.fromJson(_dataMap(json));
  }

  Future<List<Bus>> fetchBuses() async {
    final json = await _client.get('/admin/buses');
    return _list(json).map(Bus.fromJson).toList();
  }

  Future<Bus> createBus(Map<String, dynamic> payload) async {
    final json = await _client.post('/admin/buses', body: payload);
    return Bus.fromJson(_dataMap(json));
  }

  Future<Bus> updateBus(int id, Map<String, dynamic> payload) async {
    final json = await _client.put('/admin/buses/$id', body: payload);
    return Bus.fromJson(_dataMap(json));
  }

  Future<void> deleteBus(int id) async {
    await _client.delete('/admin/buses/$id');
  }

  Future<Bus> uploadBusPhoto(
    int busId, {
    required String fileName,
    required List<int> bytes,
    bool isPrimary = false,
  }) async {
    final json = await _client.postMultipart(
      '/admin/buses/$busId/photos',
      fields: {if (isPrimary) 'is_primary': '1'},
      fileField: 'photo',
      fileName: fileName,
      fileBytes: bytes,
    );
    return Bus.fromJson(_dataMap(json));
  }

  Future<Bus> deleteBusPhoto(int busId, int photoId) async {
    final json = await _client.delete('/admin/buses/$busId/photos/$photoId');
    return Bus.fromJson(_dataMap(json));
  }

  Future<Bus> uploadBusVideo(
    int busId, {
    required String fileName,
    required List<int> bytes,
  }) async {
    final json = await _client.postMultipart(
      '/admin/buses/$busId/video',
      fileField: 'video',
      fileName: fileName,
      fileBytes: bytes,
    );
    return Bus.fromJson(_dataMap(json));
  }

  Future<Bus> deleteBusVideo(int busId) async {
    final json = await _client.delete('/admin/buses/$busId/video');
    return Bus.fromJson(_dataMap(json));
  }

  Future<Bus> uploadBusLogo(
    int busId, {
    required String fileName,
    required List<int> bytes,
  }) async {
    final json = await _client.postMultipart(
      '/admin/buses/$busId/logo',
      fileField: 'logo',
      fileName: fileName,
      fileBytes: bytes,
    );
    return Bus.fromJson(_dataMap(json));
  }

  Future<Bus> deleteBusLogo(int busId) async {
    final json = await _client.delete('/admin/buses/$busId/logo');
    return Bus.fromJson(_dataMap(json));
  }

  Future<AdminSettings> fetchSettings() async {
    final json = await _client.get('/admin/settings');
    return AdminSettings.fromJson(_dataMap(json));
  }

  Future<AdminSettings> updateSettings(AdminSettings settings) async {
    final json = await _client.put(
      '/admin/settings',
      body: settings.toPayload(),
    );
    return AdminSettings.fromJson(_dataMap(json));
  }

  Map<String, dynamic> _dataMap(Map<String, dynamic> json) {
    final data = json['data'];
    if (data is Map<String, dynamic>) {
      return data;
    }
    return const {};
  }

  List<Map<String, dynamic>> _list(Map<String, dynamic> json) {
    final data = json['data'];
    if (data is List) {
      return data.whereType<Map<String, dynamic>>().toList();
    }
    return const [];
  }
}
