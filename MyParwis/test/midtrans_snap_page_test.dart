import 'package:flutter_test/flutter_test.dart';
import 'package:myparwis/features/bookings/midtrans_snap_page.dart';

void main() {
  test('detects the Midtrans finish redirect', () {
    expect(
      isMidtransFinishUrl(
        'https://example.com/payment/finish?order_id=MPW-1&status_code=200',
      ),
      isTrue,
    );
    expect(
      isMidtransFinishUrl(
        'https://app.sandbox.midtrans.com/snap/v2/vtweb/finish?order_id=MPW-2&transaction_status=settlement',
      ),
      isTrue,
    );
    expect(
      isMidtransFinishUrl('https://example.com/payment/finish'),
      isTrue,
    );
  });

  test('does not treat the Snap payment page as a finish redirect', () {
    expect(
      isMidtransFinishUrl(
        'https://app.sandbox.midtrans.com/snap/v2/vtweb/abc123',
      ),
      isFalse,
    );
    expect(isMidtransFinishUrl('https://example.com/'), isFalse);
    expect(isMidtransFinishUrl('bukan url'), isFalse);
  });
}
