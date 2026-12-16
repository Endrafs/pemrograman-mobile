import 'app_settings.dart';
import 'midtrans_simulation.dart';

class BookingPayment {
  const BookingPayment({
    required this.id,
    required this.type,
    required this.typeLabel,
    required this.amount,
    required this.amountLabel,
    required this.status,
    required this.statusLabel,
    this.provider = 'manual',
    this.providerLabel = 'Transfer Manual',
    this.providerOrderId,
    this.snapToken,
    this.snapRedirectUrl,
    this.proofUrl,
    this.note,
    this.verifiedAt,
    this.paidAt,
    this.createdAt,
  });

  final int id;
  final String type;
  final String typeLabel;
  final double amount;
  final String amountLabel;
  final String status;
  final String statusLabel;
  final String provider;
  final String providerLabel;
  final String? providerOrderId;
  final String? snapToken;
  final String? snapRedirectUrl;
  final String? proofUrl;
  final String? note;
  final DateTime? verifiedAt;
  final DateTime? paidAt;
  final DateTime? createdAt;

  bool get isUnverified => status == 'unverified';
  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';
  bool get isMidtrans => provider == 'midtrans';
  bool get isDp => type == 'dp';
  bool get isSettlement => type == 'settlement';

  factory BookingPayment.fromJson(Map<String, dynamic> json) {
    return BookingPayment(
      id: (json['id'] as num?)?.toInt() ?? 0,
      type: json['type']?.toString() ?? '',
      typeLabel: json['type_label']?.toString() ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      amountLabel: json['amount_label']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      statusLabel: json['status_label']?.toString() ?? '',
      provider: json['provider']?.toString() ?? 'manual',
      providerLabel: json['provider_label']?.toString() ?? 'Transfer Manual',
      providerOrderId: _nullable(json['provider_order_id']),
      snapToken: _nullable(json['snap_token']),
      snapRedirectUrl: _nullable(json['snap_redirect_url']),
      proofUrl: _nullable(json['proof_url']),
      note: _nullable(json['note']),
      verifiedAt: _date(json['verified_at']),
      paidAt: _date(json['paid_at']),
      createdAt: _date(json['created_at']),
    );
  }
}

class SnapPayment {
  const SnapPayment({
    required this.provider,
    required this.mode,
    required this.configured,
    this.token,
    this.redirectUrl,
    this.payment,
    this.simulation,
  });

  final String provider;
  final String mode;
  final bool configured;
  final String? token;
  final String? redirectUrl;
  final BookingPayment? payment;
  final MidtransSimulation? simulation;

  bool get isSimulation => mode == 'simulation' || !configured;
  bool get isSandbox => mode == 'sandbox';

  factory SnapPayment.fromJson(Map<String, dynamic> json) {
    final rawPayment = json['payment'];
    final rawSimulation = json['simulation'];

    return SnapPayment(
      provider: json['provider']?.toString() ?? 'midtrans',
      mode: json['mode']?.toString() ?? 'simulation',
      configured: json['configured'] == true,
      token: _nullable(json['snap_token']),
      redirectUrl: _nullable(json['redirect_url']),
      payment: rawPayment is Map<String, dynamic>
          ? BookingPayment.fromJson(rawPayment)
          : null,
      simulation: rawSimulation is Map<String, dynamic>
          ? MidtransSimulation.fromJson(rawSimulation)
          : null,
    );
  }
}

class BookingCustomer {
  const BookingCustomer({
    required this.id,
    required this.name,
    this.email,
    this.phone,
  });

  final int id;
  final String name;
  final String? email;
  final String? phone;

  factory BookingCustomer.fromJson(Map<String, dynamic> json) {
    return BookingCustomer(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      email: _nullable(json['email']),
      phone: _nullable(json['phone']),
    );
  }
}

class BookingBus {
  const BookingBus({
    required this.id,
    required this.name,
    required this.categoryLabel,
    required this.capacity,
    this.primaryPhotoUrl,
  });
  final int id;
  final String name;
  final String categoryLabel;
  final int capacity;
  final String? primaryPhotoUrl;

  factory BookingBus.fromJson(Map<String, dynamic> json) {
    return BookingBus(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      categoryLabel: json['category_label']?.toString() ?? '',
      capacity: (json['capacity'] as num?)?.toInt() ?? 0,
      primaryPhotoUrl: _nullable(json['primary_photo_url']),
    );
  }
}

class BookingDestination {
  const BookingDestination({
    required this.id,
    required this.name,
    required this.additionalPrice,
  });

  final int id;
  final String name;
  final double additionalPrice;

  factory BookingDestination.fromJson(Map<String, dynamic> json) {
    return BookingDestination(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      additionalPrice: (json['additional_price'] as num?)?.toDouble() ?? 0,
    );
  }
}

class BookingStatusEntry {
  const BookingStatusEntry({
    required this.status,
    required this.statusLabel,
    this.note,
    this.createdAt,
  });

  final String status;
  final String statusLabel;
  final String? note;
  final DateTime? createdAt;

  factory BookingStatusEntry.fromJson(Map<String, dynamic> json) {
    return BookingStatusEntry(
      status: json['status']?.toString() ?? '',
      statusLabel: json['status_label']?.toString() ?? '',
      note: _nullable(json['note']),
      createdAt: _date(json['created_at']),
    );
  }
}

class PaymentInstructions {
  const PaymentInstructions({
    required this.bank,
    required this.dpAmount,
    required this.remainingAmount,
  });

  final BankInfo bank;
  final double dpAmount;
  final double remainingAmount;

  factory PaymentInstructions.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const PaymentInstructions(
        bank: BankInfo(),
        dpAmount: 0,
        remainingAmount: 0,
      );
    }

    return PaymentInstructions(
      bank: BankInfo.fromJson(
        json['bank'] is Map<String, dynamic>
            ? json['bank'] as Map<String, dynamic>
            : null,
      ),
      dpAmount: (json['dp_amount'] as num?)?.toDouble() ?? 0,
      remainingAmount: (json['remaining_amount'] as num?)?.toDouble() ?? 0,
    );
  }
}

class Booking {
  const Booking({
    required this.id,
    required this.code,
    required this.status,
    required this.statusLabel,
    required this.startDate,
    required this.endDate,
    required this.days,
    required this.pickupPoint,
    required this.unitPrice,
    required this.destinationFee,
    required this.totalPrice,
    required this.dpPercentage,
    required this.dpAmount,
    required this.remainingAmount,
    required this.paidAmount,
    required this.isFullyPaid,
    required this.canBeCancelled,
    required this.payments,
    required this.statusHistories,
    required this.paymentInstructions,
    this.bus,
    this.destination,
    this.customer,
    this.notes,
    this.nextPaymentType,
    this.createdAt,
  });

  final int id;
  final String code;
  final String status;
  final String statusLabel;
  final DateTime startDate;
  final DateTime endDate;
  final int days;
  final String pickupPoint;
  final double unitPrice;
  final double destinationFee;
  final double totalPrice;
  final int dpPercentage;
  final double dpAmount;
  final double remainingAmount;
  final double paidAmount;
  final bool isFullyPaid;
  final bool canBeCancelled;
  final List<BookingPayment> payments;
  final List<BookingStatusEntry> statusHistories;
  final PaymentInstructions paymentInstructions;
  final BookingBus? bus;
  final BookingDestination? destination;
  final BookingCustomer? customer;
  final String? notes;
  final String? nextPaymentType;
  final DateTime? createdAt;

  bool get isActive => const [
    'pending',
    'waiting_verification',
    'confirmed',
    'on_trip',
  ].contains(status);

  String? get nextPaymentLabel {
    switch (nextPaymentType) {
      case 'dp':
        return 'DP $dpPercentage%';
      case 'settlement':
        return 'Pelunasan';
      default:
        return null;
    }
  }

  double get nextPaymentAmount {
    return nextPaymentType == 'settlement' ? remainingAmount : dpAmount;
  }

  /// Pembayaran yang sudah disetujui, dipakai untuk cetak invoice.
  List<BookingPayment> get approvedPayments {
    return payments
        .where((payment) => payment.isApproved)
        .toList(growable: false);
  }

  BookingPayment? approvedPaymentOfType(String type) {
    for (final payment in payments) {
      if (payment.isApproved && payment.type == type) {
        return payment;
      }
    }
    return null;
  }

  factory Booking.fromJson(Map<String, dynamic> json) {
    final rawPayments = json['payments'];
    final rawHistories = json['status_histories'];

    return Booking(
      id: (json['id'] as num?)?.toInt() ?? 0,
      code: json['code']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      statusLabel: json['status_label']?.toString() ?? '',
      startDate: _date(json['start_date']) ?? DateTime.now(),
      endDate: _date(json['end_date']) ?? DateTime.now(),
      days: (json['days'] as num?)?.toInt() ?? 1,
      pickupPoint: json['pickup_point']?.toString() ?? '',
      unitPrice: (json['unit_price'] as num?)?.toDouble() ?? 0,
      destinationFee: (json['destination_fee'] as num?)?.toDouble() ?? 0,
      totalPrice: (json['total_price'] as num?)?.toDouble() ?? 0,
      dpPercentage: (json['dp_percentage'] as num?)?.toInt() ?? 0,
      dpAmount: (json['dp_amount'] as num?)?.toDouble() ?? 0,
      remainingAmount: (json['remaining_amount'] as num?)?.toDouble() ?? 0,
      paidAmount: (json['paid_amount'] as num?)?.toDouble() ?? 0,
      isFullyPaid: json['is_fully_paid'] == true,
      canBeCancelled: json['can_be_cancelled'] == true,
      payments: rawPayments is List
          ? rawPayments
                .whereType<Map<String, dynamic>>()
                .map(BookingPayment.fromJson)
                .toList()
          : const [],
      statusHistories: rawHistories is List
          ? rawHistories
                .whereType<Map<String, dynamic>>()
                .map(BookingStatusEntry.fromJson)
                .toList()
          : const [],
      paymentInstructions: PaymentInstructions.fromJson(
        json['payment_instructions'] is Map<String, dynamic>
            ? json['payment_instructions'] as Map<String, dynamic>
            : null,
      ),
      bus: json['bus'] is Map<String, dynamic>
          ? BookingBus.fromJson(json['bus'] as Map<String, dynamic>)
          : null,
      destination: json['destination'] is Map<String, dynamic>
          ? BookingDestination.fromJson(
              json['destination'] as Map<String, dynamic>,
            )
          : null,
      customer: json['customer'] is Map<String, dynamic>
          ? BookingCustomer.fromJson(json['customer'] as Map<String, dynamic>)
          : null,
      notes: _nullable(json['notes']),
      nextPaymentType: _nullable(json['next_payment_type']),
      createdAt: _date(json['created_at']),
    );
  }
}

class BusAvailability {
  const BusAvailability({
    required this.available,
    required this.days,
    this.unitCount = 1,
    this.bookedUnits = 0,
    this.availableUnits = 1,
  });

  final bool available;
  final int days;
  final int unitCount;
  final int bookedUnits;
  final int availableUnits;

  factory BusAvailability.fromJson(Map<String, dynamic> json) {
    final unitCount = (json['unit_count'] as num?)?.toInt() ?? 1;
    final bookedUnits = (json['booked_units'] as num?)?.toInt() ?? 0;

    return BusAvailability(
      available: json['available'] == true,
      days: (json['days'] as num?)?.toInt() ?? 1,
      unitCount: unitCount,
      bookedUnits: bookedUnits,
      availableUnits:
          (json['available_units'] as num?)?.toInt() ??
          (unitCount - bookedUnits).clamp(0, unitCount),
    );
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
