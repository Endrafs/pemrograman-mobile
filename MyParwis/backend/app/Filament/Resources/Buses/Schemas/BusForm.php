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
use Filament\Forms\Get;
use Filament\Forms\Set;

class BusForm
{
    public static function configure(Form $form): Form
    {
        return $form
            ->schema([
                Section::make('Informasi PO Bus')
                    ->schema([
                        TextInput::make('name')
                            ->label('Nama PO Bus')
                            ->placeholder('Contoh: PHD Trans')
                            ->required()
                            ->maxLength(255)
                            ->live(onBlur: true),
                        Select::make('category')
                            ->label('Kategori')
                            ->options(Bus::categoryLabels())
                            ->default(Bus::CATEGORY_BIG_BUS)
                            ->required()
                            ->live()
                            ->afterStateUpdated(function (Set $set, ?string $state): void {
                                $seats = Bus::allowedSeats((string) $state);
                                $set('capacity', $seats[0] ?? null);
                            }),
                        Select::make('capacity')
                            ->label('Jumlah Seat')
                            ->options(function (Get $get): array {
                                $category = (string) ($get('category') ?: Bus::CATEGORY_BIG_BUS);
                                $options = [];

                                foreach (Bus::allowedSeats($category) as $seat) {
                                    $options[$seat] = $seat.' kursi';
                                }

                                return $options;
                            })
                            ->default(50)
                            ->required()
                            ->helperText('Big Bus: 50 atau 59 kursi. Medium Bus: 30 kursi.'),
                        TextInput::make('unit_count')
                            ->label('Jumlah Unit')
                            ->numeric()
                            ->minValue(1)
                            ->maxValue(999)
                            ->default(1)
                            ->suffix('unit')
                            ->required()
                            ->helperText('Menentukan berapa pesanan paralel yang boleh berjalan pada tanggal yang sama.'),
                        TextInput::make('price_per_day')
                            ->label('Tarif per Hari')
                            ->numeric()
                            ->prefix('Rp')
                            ->required(),
                        Select::make('status')
                            ->label('Status PO Bus')
                            ->options(Bus::statusLabels())
                            ->default(Bus::STATUS_ACTIVE)
                            ->required(),
                        TextInput::make('sort_order')
                            ->label('Urutan Tampil')
                            ->numeric()
                            ->default(0),
                        TextInput::make('plate_number')
                            ->label('Nomor Plat (internal)')
                            ->maxLength(30)
                            ->helperText('Opsional, tidak ditampilkan kepada pelanggan.'),
                    ])
                    ->columns(2),

                Section::make('Logo PO Bus')
                    ->description('Logo tampil di kartu katalog dan tepat di samping kiri nama PO Bus.')
                    ->schema([
                        FileUpload::make('logo_path')
                            ->label('Logo Perusahaan / PO Bus')
                            ->image()
                            ->directory('bus-logos')
                            ->disk('public')
                            ->maxSize(8192)
                            ->helperText('Format JPG, PNG, atau WEBP. Maksimal 8 MB. Gunakan gambar persegi agar rapi.')
                            ->columnSpanFull(),
                    ]),

                Section::make('Deskripsi & Fasilitas')
                    ->schema([
                        Textarea::make('description')
                            ->label('Deskripsi PO Bus')
                            ->rows(4)
                            ->columnSpanFull(),
                        TagsInput::make('facilities')
                            ->label('Fasilitas Bus')
                            ->placeholder('Tambah fasilitas lalu tekan Enter')
                            ->columnSpanFull(),
                    ]),

                Section::make('Alamat PO Bus')
                    ->schema([
                        Textarea::make('address')
                            ->label('Alamat')
                            ->rows(3)
                            ->columnSpanFull(),
                    ]),

                Section::make('Hubungi Reservasi')
                    ->description('Semua kontak bersifat opsional dan dapat diketuk pelanggan dari aplikasi.')
                    ->schema([
                        TextInput::make('whatsapp')
                            ->label('Nomor WhatsApp')
                            ->tel()
                            ->maxLength(30)
                            ->placeholder('Contoh: 081234567890'),
                        TextInput::make('instagram')
                            ->label('Akun Instagram')
                            ->maxLength(100)
                            ->placeholder('Contoh: @phdtrans'),
                        TextInput::make('email')
                            ->label('Gmail / Email')
                            ->email()
                            ->maxLength(255)
                            ->placeholder('Contoh: phdtrans@gmail.com'),
                        TextInput::make('facebook')
                            ->label('Facebook')
                            ->maxLength(255)
                            ->placeholder('Contoh: PHD Trans Pariwisata'),
                        TextInput::make('official_link')
                            ->label('Link Resmi')
                            ->url()
                            ->maxLength(512)
                            ->placeholder('https://...')
                            ->columnSpanFull(),
                    ])
                    ->columns(2),

                Section::make('Media Video')
                    ->description('Unggah MP4/WebM agar video berputar otomatis sebagai hero di halaman detail. Tautan Google Drive atau MP4/WebM langsung ikut diunduh otomatis; tautan YouTube dibuka di browser.')
                    ->schema([
                        TextInput::make('video_url')
                            ->label('URL Video (Google Drive/MP4/YouTube)')
                            ->url()
                            ->maxLength(512)
                            ->placeholder('https://drive.google.com/...')
                            ->helperText('Drive atau tautan .mp4/.webm diunduh otomatis agar diputar sebagai loop; YouTube membuka browser.')
                            ->columnSpanFull(),
                        FileUpload::make('video_path')
                            ->label('Unggah Video (diputar otomatis)')
                            ->acceptedFileTypes(['video/mp4', 'video/webm'])
                            ->directory('bus-videos')
                            ->disk('public')
                            ->maxSize(51200)
                            ->helperText('MP4 atau WebM, maksimal 50 MB. Diputar otomatis, tanpa suara, dan berulang.')
                            ->columnSpanFull(),
                    ]),

                Section::make('Galeri Foto')
                    ->description('Unggah foto PO Bus. Tandai satu foto sebagai foto utama.')
                    ->schema([
                        Repeater::make('photos')
                            ->relationship()
                            ->schema([
                                FileUpload::make('path')
                                    ->label('Foto')
                                    ->image()
                                    ->directory('buses')
                                    ->disk('public')
                                    ->maxSize(8192)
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

                Section::make('Ketentuan & Pembayaran')
                    ->schema([
                        Textarea::make('terms')
                            ->label('Ketentuan Sewa')
                            ->rows(4)
                            ->helperText('Contoh: harga belum termasuk tol, tiket wisata, dan penginapan driver.')
                            ->columnSpanFull(),
                        Textarea::make('payment_terms')
                            ->label('Ketentuan Pembayaran')
                            ->rows(4)
                            ->helperText('Contoh: DP 50% saat booking, pelunasan H-3 keberangkatan.')
                            ->columnSpanFull(),
                    ]),
            ]);
    }
}
