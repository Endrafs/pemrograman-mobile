<?php

namespace App\Http\Resources;

use App\Models\Payment;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class PaymentResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'type' => $this->type,
            'type_label' => Payment::typeLabels()[$this->type] ?? $this->type,
            'amount' => (float) $this->amount,
            'amount_label' => 'Rp'.number_format((float) $this->amount, 0, ',', '.'),
            'proof_url' => $this->proof_path ? asset('storage/'.$this->proof_path) : null,
            'status' => $this->status,
            'status_label' => Payment::statusLabels()[$this->status] ?? $this->status,
            'note' => $this->note,
            'verified_at' => $this->verified_at?->toIso8601String(),
            'created_at' => $this->created_at?->toIso8601String(),
            'booking' => $this->whenLoaded('booking', fn () => [
                'id' => $this->booking->id,
                'code' => $this->booking->code,
                'status' => $this->booking->status,
                'status_label' => $this->booking->statusLabel(),
                'total_price' => (float) $this->booking->total_price,
                'total_price_label' => 'Rp'.number_format((float) $this->booking->total_price, 0, ',', '.'),
                'customer' => $this->booking->relationLoaded('user') && $this->booking->user
                    ? [
                        'id' => $this->booking->user->id,
                        'name' => $this->booking->user->name,
                        'email' => $this->booking->user->email,
                        'phone' => $this->booking->user->phone,
                    ]
                    : null,
                'bus' => $this->booking->relationLoaded('bus') && $this->booking->bus
                    ? [
                        'id' => $this->booking->bus->id,
                        'name' => $this->booking->bus->name,
                    ]
                    : null,
            ]),
        ];
    }
}
