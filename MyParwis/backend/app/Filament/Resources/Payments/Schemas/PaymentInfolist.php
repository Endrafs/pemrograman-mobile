<?php

namespace App\Filament\Resources\Payments\Schemas;

use Filament\Infolists\Components\ImageEntry;
use Filament\Infolists\Components\TextEntry;
use Filament\Schemas\Components\Section;
use Filament\Schemas\Schema;

class PaymentInfolist
{
    public static function configure(Schema $schema): Schema
    {
        return $schema
            ->components([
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
                            ->imageHeight(320)
                            ->columnSpanFull(),
                    ])
                    ->columns(3),
            ]);
    }
}
