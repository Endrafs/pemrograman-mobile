<?php

namespace App\Filament\Resources\Buses;

use App\Filament\Resources\Buses\Pages\CreateBus;
use App\Filament\Resources\Buses\Pages\EditBus;
use App\Filament\Resources\Buses\Pages\ListBuses;
use App\Filament\Resources\Buses\Schemas\BusForm;
use App\Filament\Resources\Buses\Tables\BusesTable;
use App\Models\Bus;
use Filament\Forms\Form;
use Filament\Resources\Resource;
use Filament\Tables\Table;

class BusResource extends Resource
{
    protected static ?string $model = Bus::class;

    protected static ?string $navigationIcon = 'heroicon-o-truck';

    protected static ?string $navigationGroup = 'Master Data';

    protected static ?string $navigationLabel = 'Armada';

    protected static ?string $modelLabel = 'Armada';

    protected static ?string $pluralModelLabel = 'Armada';

    public static function form(Form $form): Form
    {
        return BusForm::configure($form);
    }

    public static function table(Table $table): Table
    {
        return BusesTable::configure($table);
    }

    public static function getPages(): array
    {
        return [
            'index' => ListBuses::route('/'),
            'create' => CreateBus::route('/create'),
            'edit' => EditBus::route('/{record}/edit'),
        ];
    }
}
