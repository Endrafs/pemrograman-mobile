<?php

namespace Database\Seeders;

use App\Models\Bus;
use Illuminate\Database\Seeder;

class BusSeeder extends Seeder
{
    public function run(): void
    {
        $buses = [
            [
                'name' => 'Rangers',
                'slug' => 'rangers',
                'plate_number' => 'B 7096 UI',
                'category' => Bus::CATEGORY_BIG_BUS,
                'capacity' => 50,
                'facilities' => ['AC', 'Reclining Seat', 'TV', 'Toilet', 'USB Charger', 'Audio'],
                'description' => 'Bus pariwisata big bus dengan kabin lega, kursi reclining, dan fasilitas hiburan untuk perjalanan jarak jauh.',
                'price_per_day' => 2000000,
                'status' => Bus::STATUS_ACTIVE,
                'sort_order' => 1,
            ],
            [
                'name' => 'Amethyst',
                'slug' => 'amethyst',
                'plate_number' => 'B 7097 UI',
                'category' => Bus::CATEGORY_PREMIUM,
                'capacity' => 50,
                'facilities' => ['AC', 'Reclining Seat', 'TV', 'Toilet', 'USB Charger', 'Audio', 'Karaoke'],
                'description' => 'Medium high deck single glass dengan tampilan premium dan kenyamanan maksimal untuk rombongan wisata.',
                'price_per_day' => 1700000,
                'status' => Bus::STATUS_ACTIVE,
                'sort_order' => 2,
            ],
            [
                'name' => 'Angelina',
                'slug' => 'angelina',
                'plate_number' => 'B 7098 UI',
                'category' => Bus::CATEGORY_BIG_BUS,
                'capacity' => 50,
                'facilities' => ['AC', 'Reclining Seat', 'TV', 'Toilet', 'USB Charger', 'Audio'],
                'description' => 'Big bus Jetbus 5 SHD yang nyaman untuk perjalanan wisata keluarga maupun rombongan.',
                'price_per_day' => 2100000,
                'status' => Bus::STATUS_ACTIVE,
                'sort_order' => 3,
            ],
            [
                'name' => 'Angelonia',
                'slug' => 'angelonia',
                'plate_number' => 'B 7099 UI',
                'category' => Bus::CATEGORY_BIG_BUS,
                'capacity' => 50,
                'facilities' => ['AC', 'Reclining Seat', 'TV', 'Toilet', 'USB Charger', 'Audio', 'Dispenser'],
                'description' => 'Armada big bus favorit dengan interior bersih, fasilitas lengkap, dan tarif kompetitif.',
                'price_per_day' => 2500000,
                'status' => Bus::STATUS_ACTIVE,
                'sort_order' => 4,
            ],
        ];

        foreach ($buses as $bus) {
            Bus::updateOrCreate(['slug' => $bus['slug']], $bus);
        }
    }
}
