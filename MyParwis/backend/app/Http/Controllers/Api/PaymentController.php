<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\StorePaymentRequest;
use App\Http\Resources\BookingResource;
use App\Http\Resources\PaymentResource;
use App\Models\AppSetting;
use App\Models\Booking;
use App\Models\Payment;
use App\Services\BookingService;
use App\Services\MidtransService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;

class PaymentController extends Controller
{
    public function __construct(private readonly BookingService $bookings) {}

    public function store(StorePaymentRequest $request, Booking $booking): JsonResponse
    {
        abort_unless($booking->user_id === $request->user()->id, 403, 'Pesanan ini bukan milik Anda.');

        $payment = $this->bookings->registerPayment(
            $booking,
            $request->string('type')->toString(),
            $request->file('proof'),
            $request->input('note'),
            $request->user()->id,
        );

        $booking->refresh()->load([
            'bus.photos',
            'bus.primaryPhoto',
            'destination',
            'payments' => fn ($query) => $query->latest(),
            'statusHistories',
        ]);

        return response()->json([
            'message' => 'Bukti pembayaran berhasil diunggah. Menunggu verifikasi admin.',
            'data' => [
                'payment' => new PaymentResource($payment),
                'booking' => new BookingResource($booking),
            ],
        ], 201);
    }

    /**
     * Membuat transaksi Payment Gateway Midtrans (Snap) untuk DP/pelunasan.
     */
    public function createSnap(
        Request $request,
        Booking $booking,
        MidtransService $midtrans,
    ): JsonResponse {
        abort_unless($booking->user_id === $request->user()->id, 403, 'Pesanan ini bukan milik Anda.');

        $validated = $request->validate([
            'type' => ['required', Rule::in([Payment::TYPE_DP, Payment::TYPE_SETTLEMENT])],
        ], [
            'type.required' => 'Jenis pembayaran wajib dipilih.',
            'type.in' => 'Jenis pembayaran tidak valid.',
        ]);

        $type = (string) $validated['type'];

        $pending = $booking->payments()
            ->where('type', $type)
            ->where('status', Payment::STATUS_UNVERIFIED)
            ->latest()
            ->first();

        if ($pending && ! $pending->isMidtrans()) {
            return response()->json([
                'message' => 'Bukti transfer sedang menunggu verifikasi admin.',
                'data' => [
                    'provider' => Payment::PROVIDER_MIDTRANS,
                    'mode' => $midtrans->mode(),
                    'configured' => $midtrans->isConfigured(),
                    'payment' => new PaymentResource($pending),
                ],
            ], 422);
        }

        if ($pending && filled($pending->snap_redirect_url)) {
            return $this->snapResponse($booking, $pending, $midtrans, reused: true);
        }

        $snap = $midtrans->isConfigured()
            ? $midtrans->createSnapTransaction(
                $booking,
                $type,
                $booking->requiredPaymentAmount($type),
            )
            : $this->simulatedSnap($booking, $type);

        $payment = $this->bookings->startMidtransPayment(
            $booking,
            $type,
            $snap,
            $request->user()->id,
        );

        return $this->snapResponse($booking, $payment, $midtrans);
    }

    /**
     * Mode simulasi: tandai transaksi Midtrans berhasil tanpa server key.
     * Endpoint ini hanya tersedia saat Midtrans belum dikonfigurasi.
     */
    public function simulate(
        Request $request,
        Booking $booking,
        Payment $payment,
        MidtransService $midtrans,
    ): JsonResponse {
        abort_unless($booking->user_id === $request->user()->id, 403, 'Pesanan ini bukan milik Anda.');
        abort_unless($payment->booking_id === $booking->id, 404, 'Transaksi tidak ditemukan.');
        abort_unless($payment->isMidtrans(), 422, 'Transaksi ini bukan pembayaran Midtrans.');
        abort_if(
            $midtrans->isConfigured(),
            422,
            'Simulasi tidak tersedia karena Midtrans sudah dikonfigurasi.',
        );

        $validated = $request->validate([
            'method' => ['nullable', 'string', 'max:40'],
        ]);

        $method = strtoupper(trim((string) ($validated['method'] ?? '')));
        $reference = $method === '' ? 'SIMULASI' : 'SIMULASI '.$method;

        $payment = $midtrans->markPaid($payment, $reference);

        return response()->json([
            'message' => 'Simulasi pembayaran Midtrans berhasil.',
            'data' => [
                'payment' => new PaymentResource($payment),
                'booking' => $this->bookingPayload($booking->refresh()),
            ],
        ]);
    }

    /**
     * Sinkronkan status transaksi Midtrans setelah pengguna menutup Snap.
     *
     * Webhook tetap jalur utama, tetapi endpoint ini membuat status tetap
     * benar ketika server lokal tidak dapat menerima notifikasi Midtrans.
     */
    public function sync(
        Request $request,
        Booking $booking,
        Payment $payment,
        MidtransService $midtrans,
    ): JsonResponse {
        abort_unless($booking->user_id === $request->user()->id, 403, 'Pesanan ini bukan milik Anda.');
        abort_unless($payment->booking_id === $booking->id, 404, 'Transaksi tidak ditemukan.');
        abort_unless($payment->isMidtrans(), 422, 'Transaksi ini bukan pembayaran Midtrans.');
        abort_if(
            ! $midtrans->isConfigured(),
            422,
            'Sinkronisasi hanya tersedia saat Midtrans dikonfigurasi.',
        );

        $payment = $midtrans->syncPayment($payment);

        return response()->json([
            'message' => $payment->status === Payment::STATUS_APPROVED
                ? 'Pembayaran Midtrans sudah lunas.'
                : 'Status pembayaran Midtrans diperbarui.',
            'data' => [
                'payment' => new PaymentResource($payment),
                'booking' => $this->bookingPayload($booking->refresh()),
            ],
        ]);
    }

    /**
     * Webhook notifikasi Midtrans. Keaslian diverifikasi lewat signature_key.
     */
    public function notification(Request $request, MidtransService $midtrans): JsonResponse
    {
        $payment = $midtrans->handleNotification($request->all());

        return response()->json([
            'message' => 'Notifikasi Midtrans diproses.',
            'status' => $payment->status,
        ]);
    }

    private function snapResponse(
        Booking $booking,
        Payment $payment,
        MidtransService $midtrans,
        bool $reused = false,
    ): JsonResponse {
        return response()->json([
            'message' => $midtrans->isConfigured()
                ? 'Transaksi Midtrans berhasil dibuat.'
                : 'Mode simulasi Midtrans aktif. Isi MIDTRANS_SERVER_KEY untuk transaksi nyata.',
            'data' => [
                'provider' => Payment::PROVIDER_MIDTRANS,
                'mode' => $midtrans->mode(),
                'configured' => $midtrans->isConfigured(),
                'reused' => $reused,
                'snap_token' => $payment->snap_token,
                'redirect_url' => $payment->snap_redirect_url,
                'simulation' => $midtrans->isConfigured()
                    ? null
                    : $this->simulationPayload($booking, $payment),
                'payment' => new PaymentResource($payment),
                'booking' => $this->bookingPayload($booking->refresh()),
            ],
        ], $reused ? 200 : 201);
    }

    private function bookingPayload(Booking $booking): BookingResource
    {
        $booking->load([
            'bus.photos',
            'bus.primaryPhoto',
            'destination',
            'payments' => fn ($query) => $query->latest(),
            'statusHistories',
        ]);

        return new BookingResource($booking);
    }

    /**
     * @return array{order_id: string, token: string, redirect_url: string}
     */
    private function simulatedSnap(Booking $booking, string $type): array
    {
        $orderId = strtoupper(sprintf(
            '%s-%s-SIM-%s',
            $booking->code,
            $type,
            now()->format('YmdHis'),
        ));

        return [
            'order_id' => $orderId,
            'token' => 'SIMULATION-'.$orderId,
            'redirect_url' => '',
        ];
    }

    /**
     * Detail halaman Snap tiruan untuk mode simulasi. Nomor VA dan payload QR
     * dibangkitkan dari order ID sehingga tetap konsisten saat halaman dibuka
     * ulang, tetapi tidak pernah dikirim ke Midtrans.
     *
     * @return array<string, mixed>
     */
    private function simulationPayload(Booking $booking, Payment $payment): array
    {
        $orderId = (string) $payment->provider_order_id;
        $amount = (float) $payment->amount;
        $createdAt = $payment->created_at ?? now();
        $digits = preg_replace('/\D/', '', $orderId) ?: '1234';
        $suffix = substr($digits, -4);
        $vaNumber = '3901'.str_pad((string) $booking->id, 8, '0', STR_PAD_LEFT).$suffix;

        return [
            'merchant_name' => AppSetting::current()->company_name,
            'order_id' => $orderId,
            'gross_amount' => $amount,
            'gross_amount_label' => 'Rp'.number_format($amount, 0, ',', '.'),
            'expires_at' => $createdAt->copy()->addDay()->toIso8601String(),
            'methods' => [
                [
                    'id' => 'qris',
                    'label' => 'QRIS',
                    'description' => 'Scan QRIS dengan GoPay, OVO, DANA, ShopeePay, atau m-banking.',
                    'badge' => 'Instan',
                    'qr_string' => $this->fakeQrisPayload('QRIS-'.$orderId),
                ],
                [
                    'id' => 'bca_va',
                    'label' => 'BCA Virtual Account',
                    'description' => 'Transfer tepat sesuai nominal ke nomor Virtual Account.',
                    'badge' => 'Transfer bank',
                    'bank' => 'BCA',
                    'va_number' => $vaNumber,
                ],
                [
                    'id' => 'gopay',
                    'label' => 'GoPay',
                    'description' => 'Bayar dengan saldo GoPay melalui aplikasi Gojek.',
                    'badge' => 'E-wallet',
                    'qr_string' => $this->fakeQrisPayload('GOPAY-'.$orderId),
                ],
            ],
        ];
    }

    /**
     * Membuat payload QR bergaya EMVCo lengkap dengan checksum CRC16.
     * Hanya untuk tampilan simulasi; bukan QR pembayaran yang valid.
     */
    private function fakeQrisPayload(string $seed): string
    {
        $merchantId = str_pad(
            (string) (abs(crc32($seed)) % 100000000000000),
            15,
            '0',
            STR_PAD_LEFT,
        );

        $payload = '00020101021226670016ID.CO.QRIS.WWW0118'.$merchantId
            .'5204581253033605802ID5914MyParwis Demo6007Jakarta6304';

        return $payload.strtoupper(sprintf('%04X', $this->crc16($payload)));
    }

    private function crc16(string $data): int
    {
        $crc = 0xFFFF;

        foreach (str_split($data) as $char) {
            $crc ^= ord($char) << 8;

            for ($bit = 0; $bit < 8; $bit++) {
                $crc = ($crc & 0x8000) !== 0
                    ? (($crc << 1) ^ 0x1021)
                    : ($crc << 1);
                $crc &= 0xFFFF;
            }
        }

        return $crc;
    }
}
