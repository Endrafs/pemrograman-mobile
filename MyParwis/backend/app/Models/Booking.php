<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Booking extends Model
{
    use HasFactory;

    public const STATUS_PENDING = 'pending';

    public const STATUS_WAITING_VERIFICATION = 'waiting_verification';

    public const STATUS_CONFIRMED = 'confirmed';

    public const STATUS_ON_TRIP = 'on_trip';

    public const STATUS_COMPLETED = 'completed';

    public const STATUS_CANCELLED = 'cancelled';

    public const BLOCKING_STATUSES = [
        self::STATUS_PENDING,
        self::STATUS_WAITING_VERIFICATION,
        self::STATUS_CONFIRMED,
        self::STATUS_ON_TRIP,
    ];

    protected $fillable = [
        'code',
        'user_id',
        'bus_id',
        'destination_id',
        'start_date',
        'end_date',
        'pickup_point',
        'notes',
        'days',
        'unit_price',
        'destination_fee',
        'total_price',
        'dp_percentage',
        'dp_amount',
        'remaining_amount',
        'status',
        'cancelled_at',
        'completed_at',
    ];

    protected function casts(): array
    {
        return [
            'start_date' => 'date',
            'end_date' => 'date',
            'days' => 'integer',
            'unit_price' => 'decimal:2',
            'destination_fee' => 'decimal:2',
            'total_price' => 'decimal:2',
            'dp_percentage' => 'integer',
            'dp_amount' => 'decimal:2',
            'remaining_amount' => 'decimal:2',
            'cancelled_at' => 'datetime',
            'completed_at' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function bus(): BelongsTo
    {
        return $this->belongsTo(Bus::class);
    }

    public function destination(): BelongsTo
    {
        return $this->belongsTo(Destination::class);
    }

    public function payments(): HasMany
    {
        return $this->hasMany(Payment::class);
    }

    public function statusHistories(): HasMany
    {
        return $this->hasMany(BookingStatusHistory::class)->latest();
    }

    public function scopeBlocking(Builder $query): Builder
    {
        return $query->whereIn('status', self::BLOCKING_STATUSES);
    }

    public static function statusLabels(): array
    {
        return [
            self::STATUS_PENDING => 'Pending',
            self::STATUS_WAITING_VERIFICATION => 'Menunggu Verifikasi',
            self::STATUS_CONFIRMED => 'Dikonfirmasi',
            self::STATUS_ON_TRIP => 'Berjalan',
            self::STATUS_COMPLETED => 'Selesai',
            self::STATUS_CANCELLED => 'Dibatalkan',
        ];
    }

    public function statusLabel(): string
    {
        return self::statusLabels()[$this->status] ?? $this->status;
    }

    public function paidAmount(): float
    {
        return (float) $this->payments
            ->where('status', Payment::STATUS_APPROVED)
            ->sum('amount');
    }

    public function isFullyPaid(): bool
    {
        return $this->paidAmount() >= (float) $this->total_price;
    }

    public function hasApprovedPayment(string $type): bool
    {
        return $this->payments
            ->where('type', $type)
            ->where('status', Payment::STATUS_APPROVED)
            ->isNotEmpty();
    }

    public function hasPendingPayment(string $type): bool
    {
        return $this->payments
            ->where('type', $type)
            ->where('status', Payment::STATUS_UNVERIFIED)
            ->isNotEmpty();
    }

    /**
     * Transaksi Midtrans yang belum dibayar tidak mengunci tagihan berikutnya:
     * pengguna masih bisa membuka kembali halaman pembayaran atau beralih ke
     * transfer manual. Hanya bukti transfer yang menunggu verifikasi admin
     * yang menahan tombol pembayaran.
     */
    public function hasPendingManualPayment(string $type): bool
    {
        return $this->payments
            ->where('type', $type)
            ->where('status', Payment::STATUS_UNVERIFIED)
            ->contains(fn (Payment $payment) => ! $payment->isMidtrans());
    }

    public function requiredPaymentAmount(string $type): float
    {
        return $type === Payment::TYPE_DP
            ? (float) $this->dp_amount
            : (float) $this->remaining_amount;
    }

    public function nextPaymentType(): ?string
    {
        if ($this->status === self::STATUS_CANCELLED || $this->status === self::STATUS_COMPLETED) {
            return null;
        }

        if ($this->hasPendingManualPayment(Payment::TYPE_DP)
            || $this->hasPendingManualPayment(Payment::TYPE_SETTLEMENT)) {
            return null;
        }

        if (! $this->hasApprovedPayment(Payment::TYPE_DP)) {
            return Payment::TYPE_DP;
        }

        if (! $this->isFullyPaid()) {
            return Payment::TYPE_SETTLEMENT;
        }

        return null;
    }

    public function canBeCancelled(): bool
    {
        if ($this->status === self::STATUS_PENDING) {
            return true;
        }

        if ($this->status !== self::STATUS_WAITING_VERIFICATION) {
            return false;
        }

        // Once the DP is verified the trip is locked; a settlement proof
        // awaiting review must not reopen cancellation.
        return ! $this->hasApprovedPayment(Payment::TYPE_DP);
    }

    public function transitionTo(string $status, ?string $note = null, ?int $changedBy = null): void
    {
        $previous = $this->status;

        $this->status = $status;

        if ($status === self::STATUS_CANCELLED && $this->cancelled_at === null) {
            $this->cancelled_at = now();
        }

        if ($status === self::STATUS_COMPLETED && $this->completed_at === null) {
            $this->completed_at = now();
        }

        $this->save();

        if ($previous === $status) {
            return;
        }

        $this->statusHistories()->create([
            'status' => $status,
            'note' => $note,
            'changed_by' => $changedBy,
        ]);
    }
}
