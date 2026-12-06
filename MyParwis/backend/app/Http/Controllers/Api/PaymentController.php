<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\StorePaymentRequest;
use App\Http\Resources\BookingResource;
use App\Http\Resources\PaymentResource;
use App\Models\Booking;
use App\Services\BookingService;
use Illuminate\Http\JsonResponse;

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
}
