import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:myparwis/features/bookings/invoice_document.dart';
import 'package:myparwis/models/app_settings.dart';
import 'package:myparwis/models/booking.dart';
import 'package:pdf/widgets.dart' as pw;

BookingPayment _payment({
  int id = 7,
  String type = 'dp',
  String status = 'approved',
}) {
  return BookingPayment(
    id: id,
    type: type,
    typeLabel: type == 'settlement' ? 'Pelunasan' : 'DP 50%',
    amount: type == 'settlement' ? 2000000 : 2000000,
    amountLabel: 'Rp 2.000.000',
    status: status,
    statusLabel: 'Disetujui',
    provider: 'midtrans',
    providerLabel: 'Midtrans',
    paidAt: DateTime(2026, 12, 14),
    createdAt: DateTime(2026, 12, 14),
  );
}

Booking _booking({required List<BookingPayment> payments}) {
  return Booking(
    id: 1,
    code: 'BK20261214001',
    status: 'confirmed',
    statusLabel: 'Dikonfirmasi',
    startDate: DateTime(2026, 12, 20),
    endDate: DateTime(2026, 12, 22),
    days: 3,
    pickupPoint: 'Terminal Purabaya',
    unitPrice: 1500000,
    destinationFee: 500000,
    totalPrice: 4000000,
    dpPercentage: 50,
    dpAmount: 2000000,
    remainingAmount: 2000000,
    paidAmount: 2000000,
    isFullyPaid: false,
    canBeCancelled: false,
    payments: payments,
    statusHistories: const [],
    paymentInstructions: const PaymentInstructions(
      bank: BankInfo(
        name: 'Bank Mandiri',
        accountNumber: '1234567890',
        accountName: 'MyParwis',
      ),
      dpAmount: 2000000,
      remainingAmount: 2000000,
    ),
    bus: const BookingBus(
      id: 1,
      name: 'Bus Pariwisata',
      categoryLabel: 'Big Bus',
      capacity: 50,
    ),
    customer: const BookingCustomer(
      id: 1,
      name: 'Pengguna Uji',
      email: 'user@example.com',
      phone: '08123456789',
    ),
    createdAt: DateTime(2026, 12, 14),
  );
}

void main() {
  late pw.Font regularFont;
  late pw.Font boldFont;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await initializeDateFormatting('id_ID');
    regularFont = pw.Font.ttf(
      await rootBundle.load('assets/fonts/PlusJakartaSans-Regular.ttf'),
    );
    boldFont = pw.Font.ttf(
      await rootBundle.load('assets/fonts/PlusJakartaSans-Bold.ttf'),
    );
  });

  test('invoice DP menghasilkan berkas PDF yang valid', () async {
    final payment = _payment();
    final booking = _booking(payments: [payment]);

    final bytes = await buildInvoicePdf(
      settings: AppSettings.fallback,
      booking: booking,
      payment: payment,
      regularFont: regularFont,
      boldFont: boldFont,
    );

    expect(bytes, isNotEmpty);
    expect(
      utf8.decode(bytes.sublist(0, 5), allowMalformed: true),
      startsWith('%PDF'),
    );
    expect(invoiceNumber(booking, payment), 'INV-BK20261214001-DP-7');
  });

  test('invoice pelunasan tetap dibuat walau beberapa pembayaran', () async {
    final dp = _payment(id: 7);
    final settlement = _payment(id: 9, type: 'settlement');
    final booking = _booking(payments: [dp, settlement]);

    final bytes = await buildInvoicePdf(
      settings: AppSettings.fallback,
      booking: booking,
      payment: settlement,
      regularFont: regularFont,
      boldFont: boldFont,
    );

    expect(bytes.length, greaterThan(1000));
    expect(
      invoiceNumber(booking, settlement),
      'INV-BK20261214001-SETTLEMENT-9',
    );
  });
}
