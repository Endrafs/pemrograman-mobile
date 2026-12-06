<?php

namespace App\Http\Resources;

use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class DestinationResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'name' => $this->name,
            'slug' => $this->slug,
            'additional_price' => (float) $this->additional_price,
            'additional_price_label' => 'Rp'.number_format((float) $this->additional_price, 0, ',', '.'),
        ];
    }
}
