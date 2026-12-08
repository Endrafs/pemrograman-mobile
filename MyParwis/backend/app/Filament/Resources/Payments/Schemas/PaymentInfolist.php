<?php

namespace App\Filament\Resources\Payments\Schemas;

use Filament\Infolists\Components\ImageEntry;
use Filament\Infolists\Components\Section;
use Filament\Infolists\Components\TextEntry;
use Filament\Infolists\Infolist;

class PaymentInfolist
{
    public static function configure(Infolist $infolist): Infolist
    {
        return $infolist
            ->schema([
                Section::make('Detail Pembayaran')
                    ->schema([
                        TextEntry::make('booking.code')
                            ->label('Kode Pesanan'),
                        TextEntry::make('booking.user.name')
                            ->label('Pelanggan'),
                        TextEntry::make('type_label')
                            ->label('Jenis Pembayaran'),
                        TextEntry::make('amount')
                            ->label('Nominal')
                            ->formatStateUsing(fn ($state): string => 'Rp'.number_format((float) $state, 0, ',', '.')),
                        TextEntry::make('status_label')
                            ->label('Status'),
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
                            ->height(320)
                            ->columnSpanFull(),
                    ])
                    ->columns(3),
            ]);
    }
}
