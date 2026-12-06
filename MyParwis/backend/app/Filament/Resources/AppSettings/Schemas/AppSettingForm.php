<?php

namespace App\Filament\Resources\AppSettings\Schemas;

use Filament\Forms\Components\ColorPicker;
use Filament\Forms\Components\FileUpload;
use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\TextInput;
use Filament\Schemas\Components\Section;
use Filament\Schemas\Schema;

class AppSettingForm
{
    public static function configure(Schema $schema): Schema
    {
        return $schema
            ->components([
                Section::make('Identitas Aplikasi')
                    ->schema([
                        TextInput::make('company_name')
                            ->label('Nama Perusahaan')
                            ->required()
                            ->maxLength(255),
                        TextInput::make('tagline')
                            ->label('Tagline')
                            ->maxLength(255),
                        Textarea::make('description')
                            ->label('Deskripsi Singkat')
                            ->rows(3)
                            ->columnSpanFull(),
                        FileUpload::make('logo_path')
                            ->label('Logo')
                            ->image()
                            ->directory('settings')
                            ->disk('public')
                            ->maxSize(2048),
                        FileUpload::make('hero_path')
                            ->label('Foto Hero Beranda')
                            ->image()
                            ->directory('settings')
                            ->disk('public')
                            ->maxSize(4096),
                        TextInput::make('whatsapp')
                            ->label('Nomor WhatsApp')
                            ->tel()
                            ->maxLength(30),
                        TextInput::make('instagram')
                            ->label('Instagram')
                            ->maxLength(100),
                        TextInput::make('address')
                            ->label('Alamat')
                            ->maxLength(255)
                            ->columnSpanFull(),
                    ])
                    ->columns(2),

                Section::make('Tampilan Aplikasi')
                    ->schema([
                        ColorPicker::make('accent_color')
                            ->label('Warna Aksen')
                            ->default('#7C3AED')
                            ->required(),
                        TextInput::make('dp_percentage')
                            ->label('Persentase DP')
                            ->numeric()
                            ->minValue(1)
                            ->maxValue(100)
                            ->suffix('%')
                            ->default(50)
                            ->required(),
                    ])
                    ->columns(2),

                Section::make('Informasi Pembayaran')
                    ->schema([
                        TextInput::make('bank_name')
                            ->label('Nama Bank')
                            ->maxLength(100),
                        TextInput::make('bank_account_number')
                            ->label('Nomor Rekening')
                            ->maxLength(50),
                        TextInput::make('bank_account_name')
                            ->label('Nama Pemilik Rekening')
                            ->maxLength(255),
                    ])
                    ->columns(3),
            ]);
    }
}
