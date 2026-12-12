import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myparwis/features/bookings/midtrans_simulation_page.dart';
import 'package:myparwis/models/booking.dart';
import 'package:myparwis/models/midtrans_simulation.dart';

SnapPayment _buildSnap() {
  return SnapPayment(
    provider: 'midtrans',
    mode: 'simulation',
    configured: false,
    token: 'SIMULATION-MPW-TEST-DP',
    payment: const BookingPayment(
      id: 9,
      type: 'dp',
      typeLabel: 'DP',
      amount: 1700000,
      amountLabel: 'Rp1.700.000',
      status: 'unverified',
      statusLabel: 'Menunggu Pembayaran',
      provider: 'midtrans',
      providerLabel: 'Midtrans',
      providerOrderId: 'MPW-TEST-DP-SIM-1',
    ),
    simulation: MidtransSimulation(
      merchantName: 'MyParwis',
      orderId: 'MPW-TEST-DP-SIM-1',
      grossAmount: 1700000,
      grossAmountLabel: 'Rp1.700.000',
      expiresAt: DateTime.now().add(const Duration(hours: 1)),
      methods: const [
        MidtransSimMethod(
          id: 'qris',
          label: 'QRIS',
          description: 'Scan QRIS dengan aplikasi pembayaran.',
          badge: 'Instan',
          qrString: '00020101021226670016ID.CO.QRIS.WWW6304ABCD',
        ),
        MidtransSimMethod(
          id: 'bca_va',
          label: 'BCA Virtual Account',
          description: 'Transfer ke nomor Virtual Account.',
          badge: 'Transfer bank',
          bank: 'BCA',
          vaNumber: '3901000000091234',
        ),
        MidtransSimMethod(
          id: 'gopay',
          label: 'GoPay',
          description: 'Bayar dengan saldo GoPay.',
          badge: 'E-wallet',
          qrString: '00020101021226670016ID.CO.QRIS.WWW6304EFGH',
        ),
      ],
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('simulation page shows methods and pays with the selected one', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var paidWith = '';

    await tester.pumpWidget(
      MaterialApp(
        home: MidtransSimulationPage(
          snap: _buildSnap(),
          bookingCode: 'MPW-TEST',
          paymentLabel: 'DP 50%',
          onSimulate: (paymentId, method) async {
            paidWith = '$paymentId:$method';
          },
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);

    expect(find.text('Rp1.700.000'), findsWidgets);
    expect(find.text('QRIS'), findsWidgets);
    expect(find.text('BCA Virtual Account'), findsOneWidget);
    expect(find.text('GoPay'), findsOneWidget);

    await tester.tap(find.text('BCA Virtual Account'));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('3901000000091234'), findsOneWidget);

    await tester.tap(find.byKey(const Key('simulation_pay_button')));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('Konfirmasi pembayaran'), findsOneWidget);

    await tester.tap(find.byKey(const Key('simulation_confirm_pay')));
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(milliseconds: 100));

    expect(paidWith, '9:bca_va');
    expect(find.text('Pembayaran Berhasil'), findsOneWidget);

    // Lepas halaman agar Timer countdown ikut dibatalkan.
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
