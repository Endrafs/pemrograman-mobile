<?php

namespace App\Models;

use App\Services\BusVideoImporter;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;

class Bus extends Model
{
    use HasFactory;

    public const STATUS_ACTIVE = 'active';

    public const STATUS_MAINTENANCE = 'maintenance';

    public const STATUS_INACTIVE = 'inactive';

    public const CATEGORY_BIG_BUS = 'big_bus';

    public const CATEGORY_MEDIUM_BUS = 'medium_bus';

    protected $fillable = [
        'name',
        'slug',
        'plate_number',
        'category',
        'capacity',
        'unit_count',
        'facilities',
        'description',
        'address',
        'whatsapp',
        'instagram',
        'email',
        'facebook',
        'official_link',
        'video_url',
        'video_path',
        'logo_path',
        'terms',
        'payment_terms',
        'price_per_day',
        'status',
        'sort_order',
    ];

    protected function casts(): array
    {
        return [
            'facilities' => 'array',
            'price_per_day' => 'decimal:2',
            'capacity' => 'integer',
            'unit_count' => 'integer',
            'sort_order' => 'integer',
        ];
    }

    protected static function booted(): void
    {
        static::saving(function (Bus $bus): void {
            if (blank($bus->slug)) {
                $bus->slug = Str::slug($bus->name);
            }
        });

        static::saved(function (Bus $bus): void {
            // Tautan Google Drive/MP4 baru diunduh ke penyimpanan lokal supaya
            // hero dapat diputar otomatis tanpa tombol play. Saat model baru
            // dibuat, Eloquent belum mencatat "changes", jadi cek juga
            // wasRecentlyCreated.
            if ($bus->wasRecentlyCreated || $bus->wasChanged('video_url')) {
                app(BusVideoImporter::class)->import($bus, replace: true);
            }
        });
    }

    public function photos(): HasMany
    {
        return $this->hasMany(BusPhoto::class)->orderBy('sort_order');
    }

    public function primaryPhoto(): HasOne
    {
        return $this->hasOne(BusPhoto::class)->where('is_primary', true)->orderBy('sort_order');
    }

    public function bookings(): HasMany
    {
        return $this->hasMany(Booking::class);
    }

    public function scopeActive(Builder $query): Builder
    {
        return $query->where('status', self::STATUS_ACTIVE);
    }

    public function categoryLabel(): string
    {
        return self::categoryLabels()[$this->category] ?? $this->category;
    }

    public static function categoryLabels(): array
    {
        return [
            self::CATEGORY_BIG_BUS => 'Big Bus',
            self::CATEGORY_MEDIUM_BUS => 'Medium Bus',
        ];
    }

    public static function seatOptions(): array
    {
        return [
            self::CATEGORY_BIG_BUS => [50, 59],
            self::CATEGORY_MEDIUM_BUS => [30],
        ];
    }

    public static function allowedSeats(string $category): array
    {
        return self::seatOptions()[$category] ?? [];
    }

    public function seatOptionsForCategory(): array
    {
        return self::allowedSeats($this->category);
    }

    public function videoPathUrl(): ?string
    {
        if (! $this->video_path || ! Storage::disk('public')->exists($this->video_path)) {
            return null;
        }

        return asset('storage/'.$this->video_path);
    }

    public function logoUrl(): ?string
    {
        return $this->logo_path ? asset('storage/'.$this->logo_path) : null;
    }

    public static function statusLabels(): array
    {
        return [
            self::STATUS_ACTIVE => 'Aktif',
            self::STATUS_MAINTENANCE => 'Perawatan',
            self::STATUS_INACTIVE => 'Nonaktif',
        ];
    }
}
