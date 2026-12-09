import 'booking.dart';

class AdminStats {
  const AdminStats({
    required this.totalBookings,
    required this.activeBookings,
    required this.pendingPayments,
    required this.revenue,
    required this.totalBuses,
    required this.activeBuses,
    required this.maintenanceBuses,
    required this.inactiveBuses,
    required this.totalCustomers,
  });

  final int totalBookings;
  final int activeBookings;
  final int pendingPayments;
  final double revenue;
  final int totalBuses;
  final int activeBuses;
  final int maintenanceBuses;
  final int inactiveBuses;
  final int totalCustomers;

  factory AdminStats.fromJson(Map<String, dynamic> json) {
    return AdminStats(
      totalBookings: (json['total_bookings'] as num?)?.toInt() ?? 0,
      activeBookings: (json['active_bookings'] as num?)?.toInt() ?? 0,
      pendingPayments: (json['pending_payments'] as num?)?.toInt() ?? 0,
      revenue: (json['revenue'] as num?)?.toDouble() ?? 0,
      totalBuses: (json['total_buses'] as num?)?.toInt() ?? 0,
      activeBuses: (json['active_buses'] as num?)?.toInt() ?? 0,
      maintenanceBuses: (json['maintenance_buses'] as num?)?.toInt() ?? 0,
      inactiveBuses: (json['inactive_buses'] as num?)?.toInt() ?? 0,
      totalCustomers: (json['total_customers'] as num?)?.toInt() ?? 0,
    );
  }
}

class AdminDashboard {
  const AdminDashboard({
    required this.stats,
    required this.recentBookings,
    required this.pendingPayments,
  });

  final AdminStats stats;
  final List<Booking> recentBookings;
  final List<AdminPayment> pendingPayments;

  factory AdminDashboard.fromJson(Map<String, dynamic> json) {
    final stats = json['stats'];
    final recent = json['recent_bookings'];
    final pending = json['pending_payments'];

    return AdminDashboard(
      stats: AdminStats.fromJson(
        stats is Map<String, dynamic> ? stats : const {},
      ),
      recentBookings: recent is List
          ? recent
                .whereType<Map<String, dynamic>>()
                .map(Booking.fromJson)
                .toList()
          : const [],
      pendingPayments: pending is List
          ? pending
                .whereType<Map<String, dynamic>>()
                .map(AdminPayment.fromJson)
                .toList()
          : const [],
    );
  }
}

class AdminPaymentCustomer {
  const AdminPaymentCustomer({
    required this.id,
    required this.name,
    this.email,
    this.phone,
  });

  final int id;
  final String name;
  final String? email;
  final String? phone;

  factory AdminPaymentCustomer.fromJson(Map<String, dynamic> json) {
    return AdminPaymentCustomer(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      email: _nullable(json['email']),
      phone: _nullable(json['phone']),
    );
  }
}

class AdminPaymentBooking {
  const AdminPaymentBooking({
    required this.id,
    required this.code,
    required this.status,
    required this.statusLabel,
    required this.totalPrice,
    this.customer,
    this.busName,
  });

  final int id;
  final String code;
  final String status;
  final String statusLabel;
  final double totalPrice;
  final AdminPaymentCustomer? customer;
  final String? busName;

  factory AdminPaymentBooking.fromJson(Map<String, dynamic> json) {
    final customer = json['customer'];
    final bus = json['bus'];

    return AdminPaymentBooking(
      id: (json['id'] as num?)?.toInt() ?? 0,
      code: json['code']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      statusLabel: json['status_label']?.toString() ?? '',
      totalPrice: (json['total_price'] as num?)?.toDouble() ?? 0,
      customer: customer is Map<String, dynamic>
          ? AdminPaymentCustomer.fromJson(customer)
          : null,
      busName: bus is Map<String, dynamic> ? bus['name']?.toString() : null,
    );
  }
}

class AdminPayment {
  const AdminPayment({
    required this.id,
    required this.type,
    required this.typeLabel,
    required this.amount,
    required this.status,
    required this.statusLabel,
    this.proofUrl,
    this.note,
    this.verifiedAt,
    this.createdAt,
    this.booking,
  });

  final int id;
  final String type;
  final String typeLabel;
  final double amount;
  final String status;
  final String statusLabel;
  final String? proofUrl;
  final String? note;
  final DateTime? verifiedAt;
  final DateTime? createdAt;
  final AdminPaymentBooking? booking;

  bool get isUnverified => status == 'unverified';
  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';

  factory AdminPayment.fromJson(Map<String, dynamic> json) {
    final booking = json['booking'];

    return AdminPayment(
      id: (json['id'] as num?)?.toInt() ?? 0,
      type: json['type']?.toString() ?? '',
      typeLabel: json['type_label']?.toString() ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      status: json['status']?.toString() ?? '',
      statusLabel: json['status_label']?.toString() ?? '',
      proofUrl: _nullable(json['proof_url']),
      note: _nullable(json['note']),
      verifiedAt: _date(json['verified_at']),
      createdAt: _date(json['created_at']),
      booking: booking is Map<String, dynamic>
          ? AdminPaymentBooking.fromJson(booking)
          : null,
    );
  }
}

class AdminSettings {
  const AdminSettings({
    required this.companyName,
    required this.tagline,
    required this.description,
    required this.accentHex,
    required this.dpPercentage,
    this.whatsapp,
    this.instagram,
    this.address,
    this.bankName,
    this.bankAccountNumber,
    this.bankAccountName,
  });

  final String companyName;
  final String tagline;
  final String description;
  final String accentHex;
  final int dpPercentage;
  final String? whatsapp;
  final String? instagram;
  final String? address;
  final String? bankName;
  final String? bankAccountNumber;
  final String? bankAccountName;

  factory AdminSettings.fromJson(Map<String, dynamic> json) {
    return AdminSettings(
      companyName: json['company_name']?.toString() ?? 'MyParwis',
      tagline: json['tagline']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      accentHex: json['accent_color']?.toString() ?? '#7C3AED',
      dpPercentage: (json['dp_percentage'] as num?)?.toInt() ?? 50,
      whatsapp: _nullable(json['whatsapp']),
      instagram: _nullable(json['instagram']),
      address: _nullable(json['address']),
      bankName: _nullable(json['bank_name']),
      bankAccountNumber: _nullable(json['bank_account_number']),
      bankAccountName: _nullable(json['bank_account_name']),
    );
  }

  Map<String, dynamic> toPayload() {
    return {
      'company_name': companyName.trim(),
      'tagline': _emptyToNull(tagline),
      'description': _emptyToNull(description),
      'whatsapp': _emptyToNull(whatsapp),
      'instagram': _emptyToNull(instagram),
      'address': _emptyToNull(address),
      'accent_color': accentHex.trim().toUpperCase(),
      'dp_percentage': dpPercentage,
      'bank_name': _emptyToNull(bankName),
      'bank_account_number': _emptyToNull(bankAccountNumber),
      'bank_account_name': _emptyToNull(bankAccountName),
    };
  }
}

DateTime? _date(dynamic value) {
  final text = value?.toString();
  if (text == null || text.isEmpty) {
    return null;
  }
  return DateTime.tryParse(text);
}

String? _nullable(dynamic value) {
  final text = value?.toString().trim();
  return text == null || text.isEmpty ? null : text;
}

String? _emptyToNull(String? value) {
  final text = value?.trim();
  return text == null || text.isEmpty ? null : text;
}
