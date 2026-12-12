<?php

namespace App\Filament\Resources\Buses\Tables;

use App\Models\Bus;
use Filament\Tables\Actions\BulkActionGroup;
use Filament\Tables\Actions\DeleteBulkAction;
use Filament\Tables\Actions\EditAction;
use Filament\Tables\Columns\IconColumn;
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
                ImageColumn::make('logo_path')
                    ->label('Logo')
                    ->disk('public')
                    ->circular()
                    ->size(40),
                ImageColumn::make('primaryPhoto.path')
                    ->label('Foto')
                    ->disk('public')
                    ->circular()
                    ->size(48),
                TextColumn::make('name')
                    ->label('Nama PO Bus')
                    ->searchable()
                    ->sortable(),
                TextColumn::make('category')
                    ->label('Kategori')
                    ->formatStateUsing(fn (string $state): string => Bus::categoryLabels()[$state] ?? $state)
                    ->badge()
                    ->color(fn (string $state): string => match ($state) {
                        Bus::CATEGORY_BIG_BUS => 'info',
                        Bus::CATEGORY_MEDIUM_BUS => 'success',
                        default => 'gray',
                    }),
                TextColumn::make('capacity')
                    ->label('Jumlah Seat')
                    ->suffix(' kursi')
                    ->sortable(),
                TextColumn::make('unit_count')
                    ->label('Jumlah Unit')
                    ->suffix(' unit')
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
                IconColumn::make('video_path')
                    ->label('Video')
                    ->boolean()
                    ->trueIcon('heroicon-o-video-camera')
                    ->falseIcon('heroicon-o-minus')
                    ->trueColor('success')
                    ->falseColor('gray'),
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
