<?php

namespace App\Filament\Resources\AppSettings\Tables;

use Filament\Tables\Actions\EditAction;
use Filament\Tables\Columns\ColorColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;

class AppSettingsTable
{
    public static function configure(Table $table): Table
    {
        return $table
            ->columns([
                TextColumn::make('company_name')
                    ->label('Nama Perusahaan')
                    ->searchable(),
                TextColumn::make('tagline')
                    ->label('Tagline')
                    ->limit(50),
                ColorColumn::make('accent_color')
                    ->label('Warna Aksen'),
                TextColumn::make('dp_percentage')
                    ->label('DP')
                    ->suffix('%'),
                TextColumn::make('updated_at')
                    ->label('Diperbarui')
                    ->dateTime('d M Y H:i'),
            ])
            ->actions([
                EditAction::make(),
            ]);
    }
}
