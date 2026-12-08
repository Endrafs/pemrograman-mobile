<?php

namespace App\Filament\Resources\Buses\Tables;

use App\Models\Bus;
use Filament\Tables\Actions\BulkActionGroup;
use Filament\Tables\Actions\DeleteBulkAction;
use Filament\Tables\Actions\EditAction;
use Filament\Tables\Columns\ImageColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;

class BusesTable
{
    public static function configure(Table $table): Table
    {
        return $table
            ->columns([
                ImageColumn::make('primaryPhoto.path')
                    ->label('Foto')
                    ->disk('public')
                    ->circular()
                    ->size(48),
                TextColumn::make('name')
                    ->label('Nama')
                    ->searchable()
                    ->sortable(),
                TextColumn::make('plate_number')
                    ->label('Plat')
                    ->searchable(),
                TextColumn::make('category')
                    ->label('Kategori')
                    ->formatStateUsing(fn (string $state): string => Bus::categoryLabels()[$state] ?? $state)
                    ->badge(),
                TextColumn::make('capacity')
                    ->label('Kapasitas')
                    ->suffix(' kursi')
                    ->sortable(),
                TextColumn::make('price_per_day')
                    ->label('Tarif/Hari')
                    ->formatStateUsing(fn ($state): string => 'Rp'.number_format((float) $state, 0, ',', '.'))
                    ->sortable(),
                TextColumn::make('status')
                    ->label('Status')
                    ->formatStateUsing(fn (string $state): string => Bus::statusLabels()[$state] ?? $state)
                    ->badge()
                    ->color(fn (string $state): string => match ($state) {
                        Bus::STATUS_ACTIVE => 'success',
                        Bus::STATUS_MAINTENANCE => 'warning',
                        default => 'danger',
                    }),
                TextColumn::make('photos_count')
                    ->label('Foto')
                    ->counts('photos')
                    ->suffix(' foto'),
            ])
            ->filters([
                SelectFilter::make('status')
                    ->label('Status')
                    ->options(Bus::statusLabels()),
                SelectFilter::make('category')
                    ->label('Kategori')
                    ->options(Bus::categoryLabels()),
            ])
            ->actions([
                EditAction::make(),
            ])
            ->bulkActions([
                BulkActionGroup::make([
                    DeleteBulkAction::make(),
                ]),
            ])
            ->defaultSort('sort_order');
    }
}
