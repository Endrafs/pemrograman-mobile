<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;
use Illuminate\Support\Str;

class Bus extends Model
{
    use HasFactory;

    public const STATUS_ACTIVE = 'active';

    public const STATUS_MAINTENANCE = 'maintenance';

    public const STATUS_INACTIVE = 'inactive';

    public const CATEGORY_BIG_BUS = 'big_bus';

    public const CATEGORY_MEDIUM_BUS = 'medium_bus';

    public const CATEGORY_PREMIUM = 'premium';

    protected $fillable = [
        'name',
        'slug',
        'plate_number',
        'category',
        'capacity',
        'facilities',
        'description',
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
            self::CATEGORY_PREMIUM => 'Premium',
        ];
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
