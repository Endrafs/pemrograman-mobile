<?php

namespace App\Filament\Resources\Payments\Tables;

use App\Models\Payment;
use App\Services\BookingService;
use Filament\Actions\Action;
use Filament\Actions\ViewAction;
use Filament\Forms\Components\Textarea;
use Filament\Notifications\Notification;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\ImageColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;

class PaymentsTable
{
    public static function configure(Table $table): Table
    {
        return $table
            ->columns([
                TextColumn::make('booking.code')
                    ->label('Kode Pesanan')
                    ->searchable()
                    ->copyable()
                    ->weight('bold'),
                TextColumn::make('booking.user.name')
                    ->label('Pelanggan')
                    ->searchable(),
                TextColumn::make('type')
                    ->label('Jenis')
                    ->badge()
                    ->formatStateUsing(fn (string $state): string => Payment::typeLabels()[$state] ?? $state)
                    ->color(fn (string $state): string => $state === Payment::TYPE_DP ? 'info' : 'violet'),
                TextColumn::make('amount')
                    ->label('Nominal')
                    ->formatStateUsing(fn ($state): string => 'Rp'.number_format((float) $state, 0, ',', '.'))
                    ->sortable(),
                TextColumn::make('status')
                    ->label('Status')
                    ->badge()
                    ->formatStateUsing(fn (string $state): string => Payment::statusLabels()[$state] ?? $state)
                    ->color(fn (string $state): string => match ($state) {
                        Payment::STATUS_APPROVED => 'success',
                        Payment::STATUS_REJECTED => 'danger',
                        default => 'warning',
                    }),
                ImageColumn::make('proof_path')
                    ->label('Bukti')
                    ->disk('public')
                    ->height(48),
                TextColumn::make('created_at')
                    ->label('Diunggah')
                    ->dateTime('d M Y H:i')
                    ->sortable(),
                TextColumn::make('verifier.name')
                    ->label('Diverifikasi Oleh')
                    ->placeholder('-')
                    ->toggleable(isToggledHiddenByDefault: true),
            ])
            ->filters([
                SelectFilter::make('status')
                    ->label('Status')
                    ->options(Payment::statusLabels()),
                SelectFilter::make('type')
                    ->label('Jenis')
                    ->options(Payment::typeLabels()),
            ])
            ->recordActions([
                ViewAction::make()
                    ->label('Lihat')
                    ->iconButton(),
                Action::make('approve')
                    ->label('Setujui')
                    ->icon(Heroicon::OutlinedCheckCircle)
                    ->color('success')
                    ->visible(fn (Payment $record): bool => $record->status === Payment::STATUS_UNVERIFIED)
                    ->requiresConfirmation()
                    ->modalHeading('Setujui pembayaran ini?')
                    ->modalDescription('Pembayaran akan disetujui dan status pesanan diperbarui otomatis.')
                    ->action(function (Payment $record): void {
                        app(BookingService::class)->approvePayment($record, auth()->user());

                        Notification::make()
                            ->title('Pembayaran disetujui')
                            ->success()
                            ->send();
                    }),
                Action::make('reject')
                    ->label('Tolak')
                    ->icon(Heroicon::OutlinedXCircle)
                    ->color('danger')
                    ->visible(fn (Payment $record): bool => $record->status === Payment::STATUS_UNVERIFIED)
                    ->requiresConfirmation()
                    ->modalHeading('Tolak pembayaran ini?')
                    ->schema([
                        Textarea::make('note')
                            ->label('Alasan penolakan')
                            ->required()
                            ->rows(3)
                            ->maxLength(500),
                    ])
                    ->action(function (Payment $record, array $data): void {
                        app(BookingService::class)->rejectPayment(
                            $record,
                            auth()->user(),
                            $data['note'] ?? null,
                        );

                        Notification::make()
                            ->title('Pembayaran ditolak')
                            ->warning()
                            ->send();
                    }),
            ])
            ->defaultSort('created_at', 'desc');
    }
}
