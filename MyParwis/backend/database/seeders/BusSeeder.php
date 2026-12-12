<?php

namespace Database\Seeders;

use App\Models\Bus;
use Illuminate\Database\Seeder;

class BusSeeder extends Seeder
{
    public function run(): void
    {
        $this->removeLegacySeedData();

        $buses = [
            [
                'name' => 'PHD Trans',
                'slug' => 'phd-trans-big-bus',
                'plate_number' => null,
                'category' => Bus::CATEGORY_BIG_BUS,
                'capacity' => 59,
                'unit_count' => 3,
                'facilities' => ['AC', 'Reclining Seat', 'TV', 'Toilet', 'USB Charger', 'Audio', 'Karaoke', 'Dispenser'],
                'description' => 'PHD Trans melayani sewa Big Bus 59 kursi untuk rombongan wisata, ziarah, dan perjalanan luar kota dengan kabin lega dan fasilitas lengkap.',
                'address' => 'Jl. Raya Bekasi Timur No. 18, Jakarta Timur',
                'whatsapp' => '081210001001',
                'instagram' => '@phdtrans',
                'email' => 'phdtrans@gmail.com',
                'facebook' => 'PHD Trans Pariwisata',
                'official_link' => 'https://phdtrans.example.com',
                'video_url' => null,
                'terms' => 'Harga sewa belum termasuk tol, tiket wisata, penginapan, dan konsumsi driver. Rute dan durasi menyesuaikan kesepakatan.',
                'payment_terms' => 'DP 50% saat booking untuk mengunci jadwal, pelunasan paling lambat H-3 keberangkatan.',
                'price_per_day' => 2500000,
                'status' => Bus::STATUS_ACTIVE,
                'sort_order' => 1,
            ],
            [
                'name' => 'MSM AFA Wisata',
                'slug' => 'msm-afa-wisata-big-bus',
                'plate_number' => null,
                'category' => Bus::CATEGORY_BIG_BUS,
                'capacity' => 50,
                'unit_count' => 2,
                'facilities' => ['AC', 'Reclining Seat', 'TV', 'Toilet', 'USB Charger', 'Audio', 'WiFi'],
                'description' => 'MSM AFA Wisata menyediakan Big Bus 50 kursi yang nyaman untuk wisata keluarga, study tour, dan perjalanan rombongan.',
                'address' => 'Jl. Soekarno Hatta No. 245, Bandung',
                'whatsapp' => '081210002002',
                'instagram' => '@msmafawisata',
                'email' => 'msmafawisata@gmail.com',
                'facebook' => 'MSM AFA Wisata',
                'official_link' => 'https://msmafawisata.example.com',
                'video_url' => null,
                'terms' => 'Harga sewa belum termasuk biaya tol, tiket masuk objek wisata, dan biaya menginap driver.',
                'payment_terms' => 'DP 50% saat booking, pelunasan sebelum keberangkatan dan diverifikasi admin.',
                'price_per_day' => 2200000,
                'status' => Bus::STATUS_ACTIVE,
                'sort_order' => 2,
            ],
            [
                'name' => 'Qonita Wisata',
                'slug' => 'qonita-wisata-big-bus',
                'plate_number' => null,
                'category' => Bus::CATEGORY_BIG_BUS,
                'capacity' => 59,
                'unit_count' => 2,
                'facilities' => ['AC', 'Reclining Seat', 'TV', 'Toilet', 'USB Charger', 'Audio', 'Karaoke'],
                'description' => 'Qonita Wisata menghadirkan Big Bus 59 kursi dengan interior bersih dan fasilitas hiburan untuk perjalanan jauh.',
                'address' => 'Jl. Ahmad Yani No. 77, Surabaya',
                'whatsapp' => '081210003003',
                'instagram' => '@qonitawisata',
                'email' => 'qonitawisata@gmail.com',
                'facebook' => 'Qonita Wisata',
                'official_link' => 'https://qonitawisata.example.com',
                'video_url' => null,
                'terms' => 'Harga sewa belum termasuk tol, tiket wisata, dan penginapan driver. Jadwal menyesuaikan ketersediaan unit.',
                'payment_terms' => 'DP 50% saat booking, sisa pelunasan H-3 keberangkatan.',
                'price_per_day' => 2400000,
                'status' => Bus::STATUS_ACTIVE,
                'sort_order' => 3,
            ],
            [
                'name' => 'Nagita Transport',
                'slug' => 'nagita-transport-medium-bus',
                'plate_number' => null,
                'category' => Bus::CATEGORY_MEDIUM_BUS,
                'capacity' => 30,
                'unit_count' => 4,
                'facilities' => ['AC', 'Reclining Seat', 'TV', 'USB Charger', 'Audio'],
                'description' => 'Nagita Transport melayani Medium Bus 30 kursi untuk rombongan kecil, keluarga, dan perjalanan dalam kota maupun luar kota.',
                'address' => 'Jl. Magelang KM 6 No. 12, Yogyakarta',
                'whatsapp' => '081210004004',
                'instagram' => '@nagitransport',
                'email' => 'nagitransport@gmail.com',
                'facebook' => 'Nagita Transport',
                'official_link' => 'https://nagitransport.example.com',
                'video_url' => null,
                'terms' => 'Harga sewa belum termasuk tol, tiket wisata, dan konsumsi. Unit dapat dipakai untuk rute dalam maupun luar kota.',
                'payment_terms' => 'DP 50% saat booking, pelunasan sebelum keberangkatan.',
                'price_per_day' => 1400000,
                'status' => Bus::STATUS_ACTIVE,
                'sort_order' => 4,
            ],
            [
                'name' => 'Sinar Jaya Wisata',
                'slug' => 'sinar-jaya-wisata-medium-bus',
                'plate_number' => null,
                'category' => Bus::CATEGORY_MEDIUM_BUS,
                'capacity' => 30,
                'unit_count' => 3,
                'facilities' => ['AC', 'Reclining Seat', 'TV', 'USB Charger', 'Audio', 'WiFi'],
                'description' => 'Sinar Jaya Wisata menyediakan Medium Bus 30 kursi dengan kabin nyaman untuk perjalanan rombongan kecil.',
                'address' => 'Jl. Setiabudi No. 55, Semarang',
                'whatsapp' => '081210005005',
                'instagram' => '@sinarjayawisata',
                'email' => 'sinarjayawisata@gmail.com',
                'facebook' => 'Sinar Jaya Wisata',
                'official_link' => 'https://sinarjayawisata.example.com',
                'video_url' => null,
                'terms' => 'Harga sewa belum termasuk tol, tiket wisata, dan penginapan driver bila menginap.',
                'payment_terms' => 'DP 50% saat booking, pelunasan H-3 keberangkatan.',
                'price_per_day' => 1250000,
                'status' => Bus::STATUS_ACTIVE,
                'sort_order' => 5,
            ],
            [
                'name' => 'Barokah Trans',
                'slug' => 'barokah-trans-medium-bus',
                'plate_number' => null,
                'category' => Bus::CATEGORY_MEDIUM_BUS,
                'capacity' => 30,
                'unit_count' => 2,
                'facilities' => ['AC', 'Reclining Seat', 'TV', 'USB Charger', 'Audio', 'Dispenser'],
                'description' => 'Barokah Trans melayani Medium Bus 30 kursi untuk wisata, ziarah, dan acara keluarga dengan pelayanan ramah.',
                'address' => 'Jl. Soekarno Hatta No. 9, Malang',
                'whatsapp' => '081210006006',
                'instagram' => '@barokah.trans',
                'email' => 'barokahtrans@gmail.com',
                'facebook' => 'Barokah Trans',
                'official_link' => 'https://barokahtrans.example.com',
                'video_url' => null,
                'terms' => 'Harga sewa belum termasuk tol, tiket wisata, dan konsumsi. Rute menyesuaikan kesepakatan.',
                'payment_terms' => 'DP 50% saat booking, pelunasan sebelum keberangkatan.',
                'price_per_day' => 1300000,
                'status' => Bus::STATUS_ACTIVE,
                'sort_order' => 6,
            ],
        ];

        foreach ($buses as $bus) {
            Bus::updateOrCreate(['slug' => $bus['slug']], $bus);
        }
    }

    private function removeLegacySeedData(): void
    {
        $legacy = Bus::query()
            ->whereIn('slug', ['rangers', 'amethyst', 'angelina', 'angelonia'])
            ->get();

        foreach ($legacy as $bus) {
            if ($bus->bookings()->exists()) {
                $bus->update(['status' => Bus::STATUS_INACTIVE]);

                continue;
            }

            $bus->photos()->delete();
            $bus->delete();
        }
    }
}
