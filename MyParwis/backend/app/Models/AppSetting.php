<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class AppSetting extends Model
{
    use HasFactory;

    protected $fillable = [
        'company_name',
        'tagline',
        'description',
        'logo_path',
        'hero_path',
        'whatsapp',
        'instagram',
        'address',
        'accent_color',
        'dp_percentage',
        'bank_name',
        'bank_account_number',
        'bank_account_name',
    ];

    protected function casts(): array
    {
        return [
            'dp_percentage' => 'integer',
        ];
    }

    public static function defaults(): array
    {
        return [
            'company_name' => 'MyParwis',
            'tagline' => 'Sewa Bus Pariwisata Nyaman & Terpercaya',
            'description' => 'MyParwis menyediakan armada bus pariwisata berkualitas dengan fasilitas modern. Booking mudah, harga transparan, dan pengalaman perjalanan yang tak terlupakan.',
            'accent_color' => '#7C3AED',
            'dp_percentage' => 50,
            'whatsapp' => '081234567890',
            'instagram' => 'myparwis',
            'address' => 'Indonesia',
            'bank_name' => 'Bank Mandiri',
            'bank_account_number' => '1234567890',
            'bank_account_name' => 'MyParwis',
        ];
    }

    public static function current(): self
    {
        return static::query()->firstOrCreate([], static::defaults());
    }

    public function getLogoUrlAttribute(): ?string
    {
        return $this->logo_path ? asset('storage/'.$this->logo_path) : null;
    }

    public function getHeroUrlAttribute(): ?string
    {
        return $this->hero_path ? asset('storage/'.$this->hero_path) : null;
    }

    public function toPublicArray(): array
    {
        return [
            'company_name' => $this->company_name,
            'tagline' => $this->tagline,
            'description' => $this->description,
            'logo_url' => $this->logo_url,
            'hero_url' => $this->hero_url,
            'whatsapp' => $this->whatsapp,
            'instagram' => $this->instagram,
            'address' => $this->address,
            'accent_color' => $this->accent_color,
            'dp_percentage' => $this->dp_percentage,
            'bank' => [
                'name' => $this->bank_name,
                'account_number' => $this->bank_account_number,
                'account_name' => $this->bank_account_name,
            ],
        ];
    }

    /**
     * Payload for the admin settings form. Unlike the public payload this
     * exposes the editable bank fields directly so the form does not have to
     * dig through the nested public `bank` object.
     */
    public function toAdminArray(): array
    {
        return [
            ...$this->toPublicArray(),
            'bank_name' => $this->bank_name,
            'bank_account_number' => $this->bank_account_number,
            'bank_account_name' => $this->bank_account_name,
            'logo_path' => $this->logo_path,
            'hero_path' => $this->hero_path,
        ];
    }
}
