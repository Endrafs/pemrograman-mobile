<?php

namespace App\Services;

use App\Models\Booking;
use App\Models\Payment;
use Illuminate\Support\Facades\Http;
use Illuminate\Validation\ValidationException;

/**
 * Integrasi Payment Gateway Midtrans (Snap) dalam mode sandbox.
 *
 * Server key dibaca dari backend/.env:
 *   MIDTRANS_SERVER_KEY=SB-Mid-server-xxxxxxxx
 *   MIDTRANS_CLIENT_KEY=SB-Mid-client-xxxxxxxx
 *   MIDTRANS_IS_PRODUCTION=false
 *
 * Bila server key belum diisi, aplikasi memakai mode simulasi supaya alur
 * pembayaran tetap bisa dicoba tanpa akun Midtrans.
 */
class MidtransService
{
    public function isConfigured(): bool
    {
        return trim((string) config('services.midtrans.server_key')) !== '';
    }

    public function isProduction(): bool
    {
        return (bool) config('services.midtrans.is_production', false);
    }

    public function mode(): string
    {
        if (! $this->isConfigured()) {
            return 'simulation';
        }

        return $this->isProduction() ? 'production' : 'sandbox';
    }

    public function snapBaseUrl(): string
    {
        return $this->isProduction()
            ? 'https://app.midtrans.com'
            : 'https://app.sandbox.midtrans.com';
    }

    public function apiBaseUrl(): string
    {
        return $this->isProduction()
            ? 'https://api.midtrans.com'
            : 'https://api.sandbox.midtrans.com';
    }

    /**
     * Membuat transaksi Snap dan mengembalikan token + URL pembayaran.
     *
     * @return array{order_id: string, token: string, redirect_url: string}
     */
    public function createSnapTransaction(Booking $booking, string $type, float $amount): array
    {
        if (! $this->isConfigured()) {
            throw ValidationException::withMessages([
                'payment' => 'Server key Midtrans belum diisi di backend/.env.',
            ]);
        }

        $orderId = $this->makeOrderId($booking, $type);
        $isDp = $type === Payment::TYPE_DP;
        $label = $isDp ? 'DP' : 'Pelunasan';

        $payload = [
            'transaction_details' => [
                'order_id' => $orderId,
                'gross_amount' => (int) round($amount),
            ],
            'item_details' => [[
                'id' => $booking->code.'-'.$type,
                'price' => (int) round($amount),
                'quantity' => 1,
                'name' => mb_substr($label.' '.$booking->code, 0, 50),
            ]],
            'customer_details' => [
                'first_name' => mb_substr($booking->user?->name ?? 'Pelanggan', 0, 50),
                'email' => $booking->user?->email,
                'phone' => $booking->user?->phone,
            ],
            'enabled_payments' => [
                'credit_card',
                'bca_va',
                'bni_va',
                'bri_va',
                'permata_va',
                'other_va',
                'gopay',
                'shopeepay',
                'qris',
            ],
            'callbacks' => [
                'finish' => rtrim((string) config('app.url'), '/').'/payment/finish',
            ],
        ];

        $response = Http::withBasicAuth(
            (string) config('services.midtrans.server_key'),
            '',
        )
            ->acceptJson()
            ->asJson()
            ->timeout(25)
            ->post($this->snapBaseUrl().'/snap/v1/transactions', $payload);

        if ($response->failed()) {
            $message = $response->json('error_messages.0')
                ?? $response->json('status_message')
                ?? 'Midtrans menolak permintaan pembayaran.';

            throw ValidationException::withMessages([
                'payment' => 'Gagal membuat pembayaran Midtrans: '.$message,
            ]);
        }

        $body = $response->json();

        if (empty($body['token']) || empty($body['redirect_url'])) {
            throw ValidationException::withMessages([
                'payment' => 'Midtrans tidak mengembalikan token pembayaran.',
            ]);
        }

        return [
            'order_id' => $orderId,
            'token' => (string) $body['token'],
            'redirect_url' => (string) $body['redirect_url'],
        ];
    }

    /**
     * Memproses notifikasi HTTP dari Midtrans (webhook).
     *
     * @param  array<string, mixed>  $payload
     */
    public function handleNotification(array $payload): Payment
    {
        $orderId = (string) ($payload['order_id'] ?? '');
        $statusCode = (string) ($payload['status_code'] ?? '');
        $grossAmount = (string) ($payload['gross_amount'] ?? '');
        $signature = (string) ($payload['signature_key'] ?? '');

        if ($orderId === '' || $signature === '') {
            throw ValidationException::withMessages([
                'order_id' => 'Notifikasi Midtrans tidak lengkap.',
            ]);
        }

        $expected = hash(
            'sha512',
            $orderId.$statusCode.$grossAmount.config('services.midtrans.server_key'),
        );

        if (! hash_equals($expected, $signature)) {
            throw ValidationException::withMessages([
                'signature_key' => 'Signature notifikasi Midtrans tidak valid.',
            ]);
        }

        $payment = Payment::query()
            ->where('provider', Payment::PROVIDER_MIDTRANS)
            ->where('provider_order_id', $orderId)
            ->first();

        if (! $payment) {
            throw ValidationException::withMessages([
                'order_id' => 'Transaksi Midtrans tidak ditemukan.',
            ]);
        }

        return $this->applyTransactionStatus(
            $payment,
            (string) ($payload['transaction_status'] ?? ''),
            (string) ($payload['fraud_status'] ?? ''),
            $orderId,
        );
    }

    /**
     * Ambil status transaksi langsung dari API Midtrans.
     *
     * Dipakai saat pengguna kembali dari halaman Snap. Webhook tetap menjadi
     * jalur utama, tetapi sinkronisasi ini membuat status tetap akurat ketika
     * notifikasi tidak bisa menjangkau server lokal (mis. tanpa tunnel).
     *
     * @return array<string, mixed>
     */
    public function fetchTransactionStatus(string $orderId): array
    {
        if (! $this->isConfigured()) {
            throw ValidationException::withMessages([
                'payment' => 'Server key Midtrans belum diisi di backend/.env.',
            ]);
        }

        if ($orderId === '') {
            throw ValidationException::withMessages([
                'payment' => 'Transaksi Midtrans tidak memiliki Order ID.',
            ]);
        }

        $response = Http::withBasicAuth(
            (string) config('services.midtrans.server_key'),
            '',
        )
            ->acceptJson()
            ->timeout(25)
            ->get($this->apiBaseUrl().'/v2/'.$orderId.'/status');

        if ($response->failed()) {
            $message = $response->json('status_message')
                ?? $response->json('error_messages.0')
                ?? 'Midtrans menolak permintaan status transaksi.';

            throw ValidationException::withMessages([
                'payment' => 'Gagal memeriksa status Midtrans: '.$message,
            ]);
        }

        return (array) $response->json();
    }

    /**
     * Sinkronkan status pembayaran dari API Midtrans.
     */
    public function syncPayment(Payment $payment): Payment
    {
        if ($payment->status === Payment::STATUS_APPROVED) {
            return $payment;
        }

        if (! $payment->isMidtrans()) {
            throw ValidationException::withMessages([
                'payment' => 'Transaksi ini bukan pembayaran Midtrans.',
            ]);
        }

        $payload = $this->fetchTransactionStatus(
            (string) $payment->provider_order_id,
        );

        return $this->applyTransactionStatus(
            $payment,
            (string) ($payload['transaction_status'] ?? ''),
            (string) ($payload['fraud_status'] ?? ''),
            'SYNC '.$payment->provider_order_id,
        );
    }

    /**
     * Terapkan status transaksi Midtrans ke pembayaran dan pesanan.
     */
    private function applyTransactionStatus(
        Payment $payment,
        string $transactionStatus,
        string $fraudStatus,
        ?string $reference = null,
    ): Payment {
        $paid = $transactionStatus === 'settlement'
            || ($transactionStatus === 'capture' && $fraudStatus === 'accept');

        if ($paid) {
            return $this->markPaid($payment, $reference);
        }

        if (in_array($transactionStatus, ['deny', 'cancel', 'expire', 'failure'], true)) {
            if ($payment->status === Payment::STATUS_UNVERIFIED) {
                $payment->update([
                    'status' => Payment::STATUS_REJECTED,
                    'note' => 'Pembayaran Midtrans '.$transactionStatus.'.',
                ]);
            }
        }

        return $payment->refresh();
    }

    /**
     * Menandai pembayaran Midtrans berhasil. Dipakai webhook dan mode simulasi.
     */
    public function markPaid(Payment $payment, ?string $reference = null): Payment
    {
        if ($payment->status === Payment::STATUS_APPROVED) {
            return $payment;
        }

        $payment->update([
            'status' => Payment::STATUS_APPROVED,
            'paid_at' => now(),
            'verified_at' => now(),
            'note' => 'Pembayaran online Midtrans berhasil'
                .($reference ? ' ('.$reference.')' : '').'.',
        ]);

        $booking = $payment->booking;

        if ($booking && ! in_array($booking->status, [
            Booking::STATUS_COMPLETED,
            Booking::STATUS_CANCELLED,
        ], true)) {
            $booking->transitionTo(
                Booking::STATUS_CONFIRMED,
                $payment->type === Payment::TYPE_DP
                    ? 'DP dibayar melalui Midtrans.'
                    : 'Pelunasan dibayar melalui Midtrans.',
                $booking->user_id,
            );
        }

        return $payment->refresh();
    }

    private function makeOrderId(Booking $booking, string $type): string
    {
        return strtoupper(sprintf(
            '%s-%s-%s-%03d',
            $booking->code,
            $type,
            now()->format('YmdHis'),
            random_int(100, 999),
        ));
    }
}
