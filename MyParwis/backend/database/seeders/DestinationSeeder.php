<?php

namespace Database\Seeders;

use App\Models\Destination;
use Illuminate\Database\Seeder;

class DestinationSeeder extends Seeder
{
    public function run(): void
    {
        $destinations = [
            ['name' => 'Bali', 'slug' => 'bali', 'additional_price' => 4000000],
            ['name' => 'Bandung', 'slug' => 'bandung', 'additional_price' => 3000000],
            ['name' => 'Yogyakarta', 'slug' => 'yogyakarta', 'additional_price' => 2500000],
            ['name' => 'Semarang', 'slug' => 'semarang', 'additional_price' => 2000000],
            ['name' => 'Surabaya', 'slug' => 'surabaya', 'additional_price' => 3500000],
            ['name' => 'Malang', 'slug' => 'malang', 'additional_price' => 3000000],
        ];

        foreach ($destinations as $destination) {
            Destination::updateOrCreate(
                ['slug' => $destination['slug']],
                [...$destination, 'is_active' => true],
            );
        }
    }
}
