<?php

namespace App\Services;

use App\Models\AppSetting;
use App\Models\Booking;
use App\Models\Bus;
use App\Models\Destination;
use App\Models\Payment;
use App\Models\User;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Carbon;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;

class BookingService
{
    public function overlappingBookingCount(
        Bus $bus,
        Carbon|string $startDate,
        Carbon|string $endDate,
        ?int $ignoreBookingId = null,
    ): int {
        $start = Carbon::parse($startDate)->toDateString();
        $end = Carbon::parse($endDate)->toDateString();

        return $bus->bookings()
            ->blocking()
            ->when($ignoreBookingId, fn ($query) => $query->whereKeyNot($ignoreBookingId))
            ->whereDate('start_date', '<=', $end)
            ->whereDate('end_date', '>=', $start)
            ->count();
    }

    /**
     * @return array{unit_count: int, booked_units: int, available_units: int, available: bool}
     */
    public function availabilitySummary(
        Bus $bus,
        Carbon|string $startDate,
        Carbon|string $endDate,
        ?int $ignoreBookingId = null,
    ): array {
        $unitCount = max((int) $bus->unit_count, 1);
        $bookedUnits = $this->overlappingBookingCount($bus, $startDate, $endDate, $ignoreBookingId);
        $availableUnits = max($unitCount - $bookedUnits, 0);

        return [
            'unit_count' => $unitCount,
            'booked_units' => $bookedUnits,
            'available_units' => $availableUnits,
            'available' => $availableUnits > 0,
        ];
    }

    public function isBusAvailable(
        Bus $bus,
        Carbon|string $startDate,
        Carbon|string $endDate,
        ?int $ignoreBookingId = null,
    ): bool {
        return $this->availabilitySummary($bus, $startDate, $endDate, $ignoreBookingId)['available'];
    }

    public function create(User $user, array $data): Booking
    {
        $bus = Bus::query()->active()->find($data['bus_id']);

        if (! $bus) {
            throw ValidationException::withMessages([
                'bus_id' => 'PO Bus tidak tersedia atau sedang tidak aktif.',
            ]);
        }

        $destination = null;

        if (! empty($data['destination_id'])) {
            $destination = Destination::query()->active()->find($data['destination_id']);

            if (! $destination) {
                throw ValidationException::withMessages([
                    'destination_id' => 'Tujuan tidak tersedia.',
                ]);
            }
        }

        $start = Carbon::parse($data['start_date'])->startOfDay();
        $end = Carbon::parse($data['end_date'])->startOfDay();

        if ($end->lt($start)) {
            throw ValidationException::withMessages([
                'end_date' => 'Tanggal selesai tidak boleh sebelum tanggal mulai.',
            ]);
        }

        if (! $this->isBusAvailable($bus, $start, $end)) {
            throw ValidationException::withMessages([
                'start_date' => 'PO Bus sudah dipesan penuh pada rentang tanggal tersebut. Pilih tanggal atau PO Bus lain.',
            ]);
        }

        $days = (int) $start->diffInDays($end) + 1;
        $unitPrice = (float) $bus->price_per_day;
        $destinationFee = $destination ? (float) $destination->additional_price : 0.0;
        $totalPrice = round($unitPrice * $days + $destinationFee, 2);
        $dpPercentage = (int) AppSetting::current()->dp_percentage;
        $dpAmount = round($totalPrice * $dpPercentage / 100, 2);

        return DB::transaction(function () use (
            $user,
            $bus,
            $destination,
            $data,
            $start,
            $end,
            $days,
            $unitPrice,
            $destinationFee,
            $totalPrice,
            $dpPercentage,
            $dpAmount,
        ): Booking {
            $booking = Booking::create([
                'code' => $this->generateCode(),
                'user_id' => $user->id,
                'bus_id' => $bus->id,
                'destination_id' => $destination?->id,
                'start_date' => $start->toDateString(),
                'end_date' => $end->toDateString(),
                'pickup_point' => trim((string) $data['pickup_point']),
                'notes' => isset($data['notes']) ? trim((string) $data['notes']) : null,
                'days' => $days,
                'unit_price' => $unitPrice,
                'destination_fee' => $destinationFee,
                'total_price' => $totalPrice,
                'dp_percentage' => $dpPercentage,
                'dp_amount' => $dpAmount,
                'remaining_amount' => round($totalPrice - $dpAmount, 2),
                'status' => Booking::STATUS_PENDING,
            ]);

            $booking->statusHistories()->create([
                'status' => Booking::STATUS_PENDING,
                'note' => 'Pesanan dibuat, menunggu pembayaran DP.',
                'changed_by' => $user->id,
            ]);

            return $booking;
        });
    }

    public function registerPayment(
        Booking $booking,
        string $type,
        UploadedFile $proof,
        ?string $note,
        int $changedBy,
    ): Payment {
        $amount = $this->paymentAmount($booking, $type);

        return DB::transaction(function () use ($booking, $type, $amount, $proof, $note, $changedBy): Payment {
            $pending = $this->pendingPayments($booking, $type);

            if ($pending->contains(fn (Payment $payment) => ! $payment->isMidtrans())) {
                throw ValidationException::withMessages([
                    'type' => 'Bukti pembayaran ini masih menunggu verifikasi admin.',
                ]);
            }

            // Bukti transfer manual menggantikan transaksi online yang belum
            // dibayar, sehingga pengguna tidak terjebak pada satu metode.
            $pending->each(fn (Payment $payment) => $payment->update([
                'status' => Payment::STATUS_REJECTED,
                'note' => 'Digantikan bukti transfer manual.',
            ]));

            $path = $proof->store('payment-proofs', 'public');

            $payment = $booking->payments()->create([
                'type' => $type,
                'amount' => $amount,
                'provider' => Payment::PROVIDER_MANUAL,
                'proof_path' => $path,
                'status' => Payment::STATUS_UNVERIFIED,
                'note' => $note !== null && trim($note) !== '' ? trim($note) : null,
            ]);

            $label = $type === Payment::TYPE_DP ? 'DP' : 'pelunasan';
            $booking->transitionTo(
                Booking::STATUS_WAITING_VERIFICATION,
                'Bukti pembayaran '.$label.' diunggah, menunggu verifikasi admin.',
                $changedBy,
            );

            return $payment;
        });
    }

    /**
     * Menyimpan transaksi Midtrans setelah Snap berhasil dibuat.
     *
     * @param  array{order_id: string, token: string, redirect_url: string}  $snap
     */
    public function startMidtransPayment(
        Booking $booking,
        string $type,
        array $snap,
        int $changedBy,
    ): Payment {
        $amount = $this->paymentAmount($booking, $type);

        return DB::transaction(function () use ($booking, $type, $amount, $snap): Payment {
            $pending = $this->pendingPayments($booking, $type);

            if ($pending->contains(fn (Payment $payment) => ! $payment->isMidtrans())) {
                throw ValidationException::withMessages([
                    'type' => 'Bukti transfer sedang menunggu verifikasi admin. '
                        .'Tunggu verifikasi atau gunakan pembayaran online setelahnya.',
                ]);
            }

            $pending->each(fn (Payment $payment) => $payment->update([
                'status' => Payment::STATUS_REJECTED,
                'note' => 'Digantikan transaksi Midtrans baru.',
            ]));

            return $booking->payments()->create([
                'type' => $type,
                'amount' => $amount,
                'provider' => Payment::PROVIDER_MIDTRANS,
                'provider_order_id' => $snap['order_id'],
                'snap_token' => $snap['token'],
                'snap_redirect_url' => $snap['redirect_url'],
                'status' => Payment::STATUS_UNVERIFIED,
                'note' => 'Menunggu pembayaran online Midtrans.',
            ]);
        });
    }

    /**
     * @return Collection<int, Payment>
     */
    private function pendingPayments(Booking $booking, string $type)
    {
        return $booking->payments()
            ->where('type', $type)
            ->where('status', Payment::STATUS_UNVERIFIED)
            ->get();
    }

    private function paymentAmount(Booking $booking, string $type): float
    {
        if (! in_array($booking->status, [
            Booking::STATUS_PENDING,
            Booking::STATUS_WAITING_VERIFICATION,
            Booking::STATUS_CONFIRMED,
        ], true)) {
            throw ValidationException::withMessages([
                'type' => 'Pembayaran tidak dapat dilakukan untuk status pesanan ini.',
            ]);
        }

        $hasApprovedDp = $booking->payments()
            ->where('type', Payment::TYPE_DP)
            ->where('status', Payment::STATUS_APPROVED)
            ->exists();

        if ($type === Payment::TYPE_DP && $hasApprovedDp) {
            throw ValidationException::withMessages([
                'type' => 'DP untuk pesanan ini sudah dibayar.',
            ]);
        }

        if ($type === Payment::TYPE_SETTLEMENT && ! $hasApprovedDp) {
            throw ValidationException::withMessages([
                'type' => 'Pelunasan hanya dapat dibayar setelah DP disetujui admin.',
            ]);
        }

        $amount = $type === Payment::TYPE_DP
            ? (float) $booking->dp_amount
            : (float) $booking->remaining_amount;

        if ($amount <= 0) {
            throw ValidationException::withMessages([
                'type' => 'Tidak ada tagihan yang perlu dibayar.',
            ]);
        }

        return $amount;
    }

    public function approvePayment(Payment $payment, User $admin): Payment
    {
        return DB::transaction(function () use ($payment, $admin): Payment {
            $payment->update([
                'status' => Payment::STATUS_APPROVED,
                'verified_by' => $admin->id,
                'verified_at' => now(),
            ]);

            $booking = $payment->booking;
            $label = $payment->type === Payment::TYPE_DP ? 'DP' : 'pelunasan';

            $oldStatus = $booking->status;

            if ($payment->type === Payment::TYPE_DP) {
                $booking->transitionTo(
                    Booking::STATUS_CONFIRMED,
                    'Pembayaran DP diverifikasi admin.',
                    $admin->id,
                );
            } else {
                $booking->transitionTo(
                    Booking::STATUS_CONFIRMED,
                    'Pelunasan diverifikasi admin. Pesanan siap berangkat.',
                    $admin->id,
                );
            }

            $newStatus = $booking->status;

            return $payment->refresh();
        });
    }

    public function rejectPayment(Payment $payment, User $admin, ?string $note = null): Payment
    {
        return DB::transaction(function () use ($payment, $admin, $note): Payment {
            $payment->update([
                'status' => Payment::STATUS_REJECTED,
                'verified_by' => $admin->id,
                'verified_at' => now(),
                'note' => $note !== null && trim($note) !== ''
                    ? trim($note)
                    : $payment->note,
            ]);

            $booking = $payment->booking;
            $oldStatus = $booking->status;
            $stillWaiting = $booking->payments()
                ->where('status', Payment::STATUS_UNVERIFIED)
                ->exists();

            if ($booking->status === Booking::STATUS_WAITING_VERIFICATION && ! $stillWaiting) {
                $booking->transitionTo(
                    Booking::STATUS_PENDING,
                    'Pembayaran ditolak admin'.($note ? ': '.$note : '.'),
                    $admin->id,
                );
            }

            $newStatus = $booking->status;

            return $payment->refresh();
        });
    }

    public function cancel(Booking $booking, ?int $changedBy = null, ?string $note = null): Booking
    {
        if (! $booking->canBeCancelled()) {
            throw ValidationException::withMessages([
                'status' => 'Pesanan dengan status ini tidak dapat dibatalkan.',
            ]);
        }

        $oldStatus = $booking->status;

        $booking->transitionTo(
            Booking::STATUS_CANCELLED,
            $note ?? 'Pesanan dibatalkan oleh pelanggan.',
            $changedBy,
        );

        $newStatus = $booking->status;

        return $booking->refresh();
    }

    public function generateCode(): string
    {
        do {
            $code = 'MPW-'.now()->format('ymd').'-'.strtoupper(Str::random(4));
        } while (Booking::query()->where('code', $code)->exists());

        return $code;
    }
}
