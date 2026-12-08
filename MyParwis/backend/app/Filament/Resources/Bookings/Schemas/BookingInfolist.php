<?php

namespace App\Filament\Resources\Bookings\Schemas;

use App\Models\Booking;
use App\Models\Payment;
use Filament\Infolists\Components\ImageEntry;
use Filament\Infolists\Components\RepeatableEntry;
use Filament\Infolists\Components\Section;
use Filament\Infolists\Components\TextEntry;
use Filament\Infolists\Infolist;

class BookingInfolist
{
    public static function configure(Infolist $infolist): Infolist
    {
        return $infolist
            ->schema([
                Section::make('Informasi Pesanan')
                    ->schema([
                        TextEntry::make('code')
                            ->label('Kode Pesanan')
                            ->copyable()
                            ->weight('bold'),
                        TextEntry::make('status')
                            ->label('Status')
                            ->badge()
                            ->formatStateUsing(fn (string $state): string => Booking::statusLabels()[$state] ?? $state)
                            ->color(fn (string $state): string => self::statusColor($state)),
                        TextEntry::make('created_at')
                            ->label('Dibuat')
                            ->dateTime('d M Y H:i'),
                        TextEntry::make('user.name')
                            ->label('Pelanggan'),
                        TextEntry::make('user.phone')
                            ->label('WhatsApp')
                            ->placeholder('-'),
                        TextEntry::make('bus.name')
                            ->label('Armada'),
                        TextEntry::make('destination.name')
                            ->label('Tujuan')
                            ->placeholder('Tanpa tujuan tambahan'),
                        TextEntry::make('start_date')
                            ->label('Tanggal Mulai')
                            ->date('d M Y'),
                        TextEntry::make('end_date')
                            ->label('Tanggal Selesai')
                            ->date('d M Y'),
                        TextEntry::make('days')
                            ->label('Durasi')
                            ->suffix(' hari'),
                        TextEntry::make('pickup_point')
                            ->label('Titik Jemput')
                            ->columnSpanFull(),
                        TextEntry::make('notes')
                            ->label('Catatan Pelanggan')
                            ->placeholder('-')
                            ->columnSpanFull(),
                    ])
                    ->columns(3),

                Section::make('Rincian Biaya')
                    ->schema([
                        TextEntry::make('unit_price')
                            ->label('Tarif per Hari')
                            ->formatStateUsing(fn ($state): string => 'Rp'.number_format((float) $state, 0, ',', '.')),
                        TextEntry::make('destination_fee')
                            ->label('Biaya Tujuan')
                            ->formatStateUsing(fn ($state): string => 'Rp'.number_format((float) $state, 0, ',', '.')),
                        TextEntry::make('total_price')
                            ->label('Total')
                            ->formatStateUsing(fn ($state): string => 'Rp'.number_format((float) $state, 0, ',', '.'))
                            ->weight('bold'),
                        TextEntry::make('dp_percentage')
                            ->label('DP')
                            ->suffix('%'),
                        TextEntry::make('dp_amount')
                            ->label('Nominal DP')
                            ->formatStateUsing(fn ($state): string => 'Rp'.number_format((float) $state, 0, ',', '.')),
                        TextEntry::make('remaining_amount')
                            ->label('Sisa Pelunasan')
                            ->formatStateUsing(fn ($state): string => 'Rp'.number_format((float) $state, 0, ',', '.')),
                    ])
                    ->columns(3),

                Section::make('Pembayaran')
                    ->schema([
                        RepeatableEntry::make('payments')
                            ->hiddenLabel()
                            ->placeholder('Belum ada pembayaran yang diunggah.')
                            ->schema([
                                TextEntry::make('type')
                                    ->label('Jenis')
                                    ->badge()
                                    ->formatStateUsing(fn (string $state): string => Payment::typeLabels()[$state] ?? $state),
                                TextEntry::make('amount')
                                    ->label('Nominal')
                                    ->formatStateUsing(fn ($state): string => 'Rp'.number_format((float) $state, 0, ',', '.')),
                                TextEntry::make('status')
                                    ->label('Status')
                                    ->badge()
                                    ->formatStateUsing(fn (string $state): string => Payment::statusLabels()[$state] ?? $state)
                                    ->color(fn (string $state): string => match ($state) {
                                        Payment::STATUS_APPROVED => 'success',
                                        Payment::STATUS_REJECTED => 'danger',
                                        default => 'warning',
                                    }),
                                TextEntry::make('created_at')
                                    ->label('Diunggah')
                                    ->dateTime('d M Y H:i'),
                                TextEntry::make('note')
                                    ->label('Catatan')
                                    ->placeholder('-')
                                    ->columnSpanFull(),
                                ImageEntry::make('proof_path')
                                    ->label('Bukti Transfer')
                                    ->disk('public')
                                    ->height(240)
                                    ->columnSpanFull(),
                            ])
                            ->columns(4),
                    ]),

                Section::make('Riwayat Status')
                    ->schema([
                        RepeatableEntry::make('statusHistories')
                            ->hiddenLabel()
                            ->schema([
                                TextEntry::make('status')
                                    ->label('Status')
                                    ->badge()
                                    ->formatStateUsing(fn (string $state): string => Booking::statusLabels()[$state] ?? $state)
                                    ->color(fn (string $state): string => self::statusColor($state)),
                                TextEntry::make('note')
                                    ->label('Catatan')
                                    ->placeholder('-'),
                                TextEntry::make('created_at')
                                    ->label('Waktu')
                                    ->dateTime('d M Y H:i'),
                            ])
                            ->columns(3),
                    ]),
            ]);
    }

    public static function statusColor(string $status): string
    {
        return match ($status) {
            Booking::STATUS_CONFIRMED => 'success',
            Booking::STATUS_ON_TRIP => 'info',
            Booking::STATUS_COMPLETED => 'gray',
            Booking::STATUS_CANCELLED => 'danger',
            Booking::STATUS_WAITING_VERIFICATION => 'warning',
            default => 'gray',
        };
    }
}
