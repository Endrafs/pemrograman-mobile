<?php

namespace App\Filament\Resources\Buses\Schemas;

use App\Models\Bus;
use Filament\Forms\Components\FileUpload;
use Filament\Forms\Components\Repeater;
use Filament\Forms\Components\Section;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\TagsInput;
use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Forms\Form;

class BusForm
{
    public static function configure(Form $form): Form
    {
        return $form
            ->schema([
                Section::make('Informasi Armada')
                    ->schema([
                        TextInput::make('name')
                            ->label('Nama Armada')
                            ->required()
                            ->maxLength(255)
                            ->live(onBlur: true),
                        TextInput::make('plate_number')
                            ->label('Nomor Plat')
                            ->maxLength(30),
                        Select::make('category')
                            ->label('Kategori')
                            ->options(Bus::categoryLabels())
                            ->default(Bus::CATEGORY_BIG_BUS)
                            ->required(),
                        TextInput::make('capacity')
                            ->label('Kapasitas Kursi')
                            ->numeric()
                            ->minValue(1)
                            ->suffix('kursi')
                            ->required(),
                        TextInput::make('price_per_day')
                            ->label('Tarif per Hari')
                            ->numeric()
                            ->prefix('Rp')
                            ->required(),
                        Select::make('status')
                            ->label('Status Unit')
                            ->options(Bus::statusLabels())
                            ->default(Bus::STATUS_ACTIVE)
                            ->required(),
                        TextInput::make('sort_order')
                            ->label('Urutan Tampil')
                            ->numeric()
                            ->default(0),
                        TagsInput::make('facilities')
                            ->label('Fasilitas')
                            ->placeholder('Tambah fasilitas lalu tekan Enter')
                            ->columnSpanFull(),
                        Textarea::make('description')
                            ->label('Deskripsi')
                            ->rows(4)
                            ->columnSpanFull(),
                    ])
                    ->columns(2),

                Section::make('Galeri Foto')
                    ->description('Unggah foto armada. Tandai satu foto sebagai foto utama.')
                    ->schema([
                        Repeater::make('photos')
                            ->relationship()
                            ->schema([
                                FileUpload::make('path')
                                    ->label('Foto')
                                    ->image()
                                    ->directory('buses')
                                    ->disk('public')
                                    ->maxSize(4096)
                                    ->required(),
                                Toggle::make('is_primary')
                                    ->label('Foto Utama')
                                    ->default(false),
                                TextInput::make('sort_order')
                                    ->label('Urutan')
                                    ->numeric()
                                    ->default(0),
                            ])
                            ->columns(3)
                            ->collapsible()
                            ->itemLabel(function (array $state): ?string {
                                $path = $state['path'] ?? null;

                                // FileUpload menyimpan nilai sebagai array walau
                                // hanya satu berkas. Ambil elemen pertama agar
                                // label repeater selalu berupa string.
                                if (is_array($path)) {
                                    $path = reset($path) ?: null;
                                }

                                if (! is_string($path) || $path === '') {
                                    return 'Foto baru';
                                }

                                return basename($path);
                            })
                            ->addActionLabel('Tambah Foto')
                            ->columnSpanFull(),
                    ]),
            ]);
    }
}
