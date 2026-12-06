<?php

namespace App\Http\Resources;

use App\Models\Bus;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class BusResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $primaryPhoto = $this->primaryPhoto ?? $this->photos->firstWhere('is_primary', true) ?? $this->photos->first();

        return [
            'id' => $this->id,
            'name' => $this->name,
            'slug' => $this->slug,
            'plate_number' => $this->plate_number,
            'category' => $this->category,
            'category_label' => Bus::categoryLabels()[$this->category] ?? $this->category,
            'capacity' => $this->capacity,
            'facilities' => $this->facilities ?? [],
            'description' => $this->description,
            'price_per_day' => (float) $this->price_per_day,
            'price_label' => 'Rp'.number_format((float) $this->price_per_day, 0, ',', '.'),
            'status' => $this->status,
            'status_label' => Bus::statusLabels()[$this->status] ?? $this->status,
            'sort_order' => $this->sort_order,
            'primary_photo_url' => $primaryPhoto?->url,
            'photos' => $this->photos->map(fn ($photo) => [
                'id' => $photo->id,
                'url' => $photo->url,
                'is_primary' => $photo->is_primary,
                'sort_order' => $photo->sort_order,
            ])->values(),
        ];
    }
}
