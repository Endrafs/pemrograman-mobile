import '../core/network/api_client.dart';
import '../models/booking.dart';

class BookingService {
  BookingService(this._client);

  final ApiClient _client;

  Future<BusAvailability> checkAvailability({
    required int busId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final json = await _client.get(
      '/buses/$busId/availability',
      query: {'start_date': _date(startDate), 'end_date': _date(endDate)},
    );

    final data = json['data'];
    if (data is Map<String, dynamic>) {
      return BusAvailability.fromJson(data);
    }
    return const BusAvailability(available: false, days: 1);
  }

  Future<List<Booking>> fetchBookings({String? status}) async {
    final json = await _client.get(
      '/bookings',
      query: {if (status != null && status.isNotEmpty) 'status': status},
    );

    final data = json['data'];
    if (data is List) {
      return data
          .whereType<Map<String, dynamic>>()
          .map(Booking.fromJson)
          .toList();
    }
    return const [];
  }

  Future<Booking> fetchBooking(String code) async {
    final json = await _client.get('/bookings/$code');
    return _bookingFrom(json);
  }

  Future<Booking> createBooking({
    required int busId,
    required DateTime startDate,
    required DateTime endDate,
    required String pickupPoint,
    int? destinationId,
    String? notes,
  }) async {
    final json = await _client.post(
      '/bookings',
      body: {
        'bus_id': busId,
        'destination_id': destinationId,
        'start_date': _date(startDate),
        'end_date': _date(endDate),
        'pickup_point': pickupPoint.trim(),
        'notes': (notes ?? '').trim().isEmpty ? null : notes!.trim(),
      },
    );

    return _bookingFrom(json);
  }

  Future<Booking> uploadPaymentProof({
    required String code,
    required String type,
    required String fileName,
    required List<int> bytes,
    String? note,
  }) async {
    final json = await _client.postMultipart(
      '/bookings/$code/payments',
      fields: {
        'type': type,
        if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
      },
      fileField: 'proof',
      fileName: fileName,
      fileBytes: bytes,
    );

    final data = json['data'];
    if (data is Map<String, dynamic> &&
        data['booking'] is Map<String, dynamic>) {
      return Booking.fromJson(data['booking'] as Map<String, dynamic>);
    }
    throw StateError('Respons pembayaran tidak valid.');
  }

  Future<SnapPayment> createSnapPayment({
    required String code,
    required String type,
  }) async {
    final json = await _client.post(
      '/bookings/$code/payments/snap',
      body: {'type': type},
    );

    final data = json['data'];
    if (data is Map<String, dynamic>) {
      return SnapPayment.fromJson(data);
    }
    throw StateError('Respons pembayaran online tidak valid.');
  }

  Future<Booking> simulateSnapPayment({
    required String code,
    required int paymentId,
    String? method,
  }) async {
    final json = await _client.post(
      '/bookings/$code/payments/$paymentId/simulate',
      body: {if (method != null && method.isNotEmpty) 'method': method},
    );

    final data = json['data'];
    if (data is Map<String, dynamic> &&
        data['booking'] is Map<String, dynamic>) {
      return Booking.fromJson(data['booking'] as Map<String, dynamic>);
    }
    throw StateError('Respons simulasi pembayaran tidak valid.');
  }

  Future<Booking> syncSnapPayment({
    required String code,
    required int paymentId,
  }) async {
    final json = await _client.post(
      '/bookings/$code/payments/$paymentId/sync',
    );

    final data = json['data'];
    if (data is Map<String, dynamic> &&
        data['booking'] is Map<String, dynamic>) {
      return Booking.fromJson(data['booking'] as Map<String, dynamic>);
    }
    throw StateError('Respons sinkronisasi pembayaran tidak valid.');
  }

  Future<Booking> cancelBooking(String code) async {
    final json = await _client.post('/bookings/$code/cancel');
    return _bookingFrom(json);
  }

  Booking _bookingFrom(Map<String, dynamic> json) {
    final data = json['data'];
    if (data is Map<String, dynamic>) {
      return Booking.fromJson(data);
    }
    throw StateError('Data pesanan tidak ditemukan.');
  }

  String _date(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}
