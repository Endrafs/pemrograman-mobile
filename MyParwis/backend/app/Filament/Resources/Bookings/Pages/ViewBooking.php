<?php

namespace App\Filament\Resources\Bookings\Pages;

use App\Filament\Resources\Bookings\BookingResource;
use App\Models\Booking;
use Filament\Actions\Action;
use Filament\Forms\Components\Textarea;
use Filament\Notifications\Notification;
use Filament\Resources\Pages\ViewRecord;
use Filament\Support\Icons\Heroicon;

class ViewBooking extends ViewRecord
{
    protected static string $resource = BookingResource::class;

    protected function getHeaderActions(): array
    {
        return [
            Action::make('confirm')
                ->label('Konfirmasi Pesanan')
                ->icon(Heroicon::OutlinedCheckCircle)
                ->color('success')
                ->visible(fn (Booking $record): bool => in_array($record->status, [
                    Booking::STATUS_PENDING,
                    Booking::STATUS_WAITING_VERIFICATION,
                ], true))
                ->requiresConfirmation()
                ->modalHeading('Konfirmasi pesanan ini?')
                ->modalDescription('Pesanan akan ditandai dikonfirmasi dan armada terkunci untuk jadwal tersebut.')
                ->action(function (Booking $record): void {
                    $record->transitionTo(
                        Booking::STATUS_CONFIRMED,
                        'Pesanan dikonfirmasi admin.',
                        auth()->id(),
                    );

                    Notification::make()
                        ->title('Pesanan dikonfirmasi')
                        ->success()
                        ->send();
                }),

            Action::make('on_trip')
                ->label('Mulai Perjalanan')
                ->icon(Heroicon::OutlinedPlayCircle)
                ->color('info')
                ->visible(fn (Booking $record): bool => $record->status === Booking::STATUS_CONFIRMED)
                ->requiresConfirmation()
                ->action(function (Booking $record): void {
                    $record->transitionTo(
                        Booking::STATUS_ON_TRIP,
                        'Perjalanan dimulai.',
                        auth()->id(),
                    );

                    Notification::make()
                        ->title('Perjalanan dimulai')
                        ->success()
                        ->send();
                }),

            Action::make('complete')
                ->label('Selesaikan')
                ->icon(Heroicon::OutlinedCheckBadge)
                ->color('success')
                ->visible(fn (Booking $record): bool => $record->status === Booking::STATUS_ON_TRIP)
                ->requiresConfirmation()
                ->modalHeading('Tandai pesanan selesai?')
                ->action(function (Booking $record): void {
                    $record->transitionTo(
                        Booking::STATUS_COMPLETED,
                        'Perjalanan selesai.',
                        auth()->id(),
                    );

                    Notification::make()
                        ->title('Pesanan selesai')
                        ->success()
                        ->send();
                }),

            Action::make('cancel')
                ->label('Batalkan')
                ->icon(Heroicon::OutlinedXCircle)
                ->color('danger')
                ->visible(fn (Booking $record): bool => $record->canBeCancelled())
                ->requiresConfirmation()
                ->modalHeading('Batalkan pesanan ini?')
                ->schema([
                    Textarea::make('note')
                        ->label('Alasan pembatalan')
                        ->rows(3)
                        ->maxLength(500),
                ])
                ->action(function (Booking $record, array $data): void {
                    $record->transitionTo(
                        Booking::STATUS_CANCELLED,
                        filled($data['note'] ?? null)
                            ? 'Dibatalkan admin: '.$data['note']
                            : 'Pesanan dibatalkan admin.',
                        auth()->id(),
                    );

                    Notification::make()
                        ->title('Pesanan dibatalkan')
                        ->success()
                        ->send();
                }),
        ];
    }
}
