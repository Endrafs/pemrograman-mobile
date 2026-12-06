<?php

namespace App\Http\Resources;

use App\Models\AppSetting;
use App\Models\Booking;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

class BookingResource extends JsonResource
{
    public function toArray(Request $request): array
    {
        $settings = AppSetting::current();
        $paidAmount = $this->paidAmount();

        return [
            'id' => $this->id,
            'code' => $this->code,
            'status' => $this->status,
            'status_label' => $this->statusLabel(),
            'start_date' => $this->start_date?->toDateString(),
            'end_date' => $this->end_date?->toDateString(),
            'days' => $this->days,
            'pickup_point' => $this->pickup_point,
            'notes' => $this->notes,
            'customer' => $this->whenLoaded('user', fn () => [
                'id' => $this->user->id,
                'name' => $this->user->name,
                'email' => $this->user->email,
                'phone' => $this->user->phone,
            ]),
            'bus' => $this->whenLoaded('bus', fn () => [
                'id' => $this->bus->id,
                'name' => $this->bus->name,
                'category_label' => $this->bus->categoryLabel(),
                'capacity' => $this->bus->capacity,
                'primary_photo_url' => $this->bus->primaryPhoto?->url
                    ?? $this->bus->photos->firstWhere('is_primary', true)?->url
                    ?? $this->bus->photos->first()?->url,
            ]),
            'destination' => $this->whenLoaded('destination', fn () => $this->destination ? [
                'id' => $this->destination->id,
                'name' => $this->destination->name,
                'additional_price' => (float) $this->destination->additional_price,
            ] : null),
            'unit_price' => (float) $this->unit_price,
            'unit_price_label' => 'Rp'.number_format((float) $this->unit_price, 0, ',', '.'),
            'destination_fee' => (float) $this->destination_fee,
            'destination_fee_label' => 'Rp'.number_format((float) $this->destination_fee, 0, ',', '.'),
            'total_price' => (float) $this->total_price,
            'total_price_label' => 'Rp'.number_format((float) $this->total_price, 0, ',', '.'),
            'dp_percentage' => $this->dp_percentage,
            'dp_amount' => (float) $this->dp_amount,
            'dp_amount_label' => 'Rp'.number_format((float) $this->dp_amount, 0, ',', '.'),
            'remaining_amount' => (float) $this->remaining_amount,
            'remaining_amount_label' => 'Rp'.number_format((float) $this->remaining_amount, 0, ',', '.'),
            'paid_amount' => $paidAmount,
            'paid_amount_label' => 'Rp'.number_format($paidAmount, 0, ',', '.'),
            'is_fully_paid' => $paidAmount >= (float) $this->total_price,
            'can_be_cancelled' => $this->canBeCancelled(),
            'next_payment_type' => $this->nextPaymentType(),
            'payments' => PaymentResource::collection($this->whenLoaded('payments')),
            'status_histories' => $this->whenLoaded('statusHistories', fn () => $this->statusHistories->map(fn ($history) => [
                'status' => $history->status,
                'status_label' => Booking::statusLabels()[$history->status] ?? $history->status,
                'note' => $history->note,
                'created_at' => $history->created_at?->toIso8601String(),
            ])->values()),
            'payment_instructions' => [
                'bank' => [
                    'name' => $settings->bank_name,
                    'account_number' => $settings->bank_account_number,
                    'account_name' => $settings->bank_account_name,
                ],
                'dp_amount' => (float) $this->dp_amount,
                'remaining_amount' => (float) $this->remaining_amount,
            ],
            'created_at' => $this->created_at?->toIso8601String(),
        ];
    }
}
