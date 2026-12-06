<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Support\Facades\Storage;

class Payment extends Model
{
    use HasFactory;

    public const TYPE_DP = 'dp';

    public const TYPE_SETTLEMENT = 'settlement';

    public const STATUS_UNVERIFIED = 'unverified';

    public const STATUS_APPROVED = 'approved';

    public const STATUS_REJECTED = 'rejected';

    protected $fillable = [
        'booking_id',
        'type',
        'amount',
        'proof_path',
        'status',
        'note',
        'verified_by',
        'verified_at',
    ];

    protected function casts(): array
    {
        return [
            'amount' => 'decimal:2',
            'verified_at' => 'datetime',
        ];
    }

    public function booking(): BelongsTo
    {
        return $this->belongsTo(Booking::class);
    }

    public function verifier(): BelongsTo
    {
        return $this->belongsTo(User::class, 'verified_by');
    }

    public function getProofUrlAttribute(): string
    {
        return Storage::disk('public')->url($this->proof_path);
    }

    public static function typeLabels(): array
    {
        return [
            self::TYPE_DP => 'DP',
            self::TYPE_SETTLEMENT => 'Pelunasan',
        ];
    }

    public static function statusLabels(): array
    {
        return [
            self::STATUS_UNVERIFIED => 'Menunggu Verifikasi',
            self::STATUS_APPROVED => 'Disetujui',
            self::STATUS_REJECTED => 'Ditolak',
        ];
    }

    public function getTypeLabelAttribute(): string
    {
        return self::typeLabels()[$this->type] ?? $this->type;
    }

    public function getStatusLabelAttribute(): string
    {
        return self::statusLabels()[$this->status] ?? $this->status;
    }
}
