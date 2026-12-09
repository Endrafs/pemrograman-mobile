class MidtransSimulation {
  const MidtransSimulation({
    required this.merchantName,
    required this.orderId,
    required this.grossAmount,
    required this.grossAmountLabel,
    required this.methods,
    this.expiresAt,
  });

  final String merchantName;
  final String orderId;
  final double grossAmount;
  final String grossAmountLabel;
  final DateTime? expiresAt;
  final List<MidtransSimMethod> methods;

  factory MidtransSimulation.fromJson(Map<String, dynamic> json) {
    final rawMethods = json['methods'];

    return MidtransSimulation(
      merchantName: json['merchant_name']?.toString() ?? 'MyParwis',
      orderId: json['order_id']?.toString() ?? '',
      grossAmount: (json['gross_amount'] as num?)?.toDouble() ?? 0,
      grossAmountLabel: json['gross_amount_label']?.toString() ?? '',
      expiresAt: DateTime.tryParse(json['expires_at']?.toString() ?? '')
          ?.toLocal(),
      methods: rawMethods is List
          ? rawMethods
                .whereType<Map<String, dynamic>>()
                .map(MidtransSimMethod.fromJson)
                .toList()
          : const [],
    );
  }
}

class MidtransSimMethod {
  const MidtransSimMethod({
    required this.id,
    required this.label,
    required this.description,
    this.badge,
    this.bank,
    this.vaNumber,
    this.qrString,
  });

  final String id;
  final String label;
  final String description;
  final String? badge;
  final String? bank;
  final String? vaNumber;
  final String? qrString;

  bool get hasQr => qrString != null && qrString!.isNotEmpty;
  bool get hasVa => vaNumber != null && vaNumber!.isNotEmpty;
  bool get isEwallet => id == 'gopay';

  factory MidtransSimMethod.fromJson(Map<String, dynamic> json) {
    return MidtransSimMethod(
      id: json['id']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      badge: _nullable(json['badge']),
      bank: _nullable(json['bank']),
      vaNumber: _nullable(json['va_number']),
      qrString: _nullable(json['qr_string']),
    );
  }

  static String? _nullable(dynamic value) {
    final text = value?.toString();
    return text == null || text.isEmpty ? null : text;
  }
}
