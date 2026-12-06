<?php

namespace Database\Seeders;

use Illuminate\Database\Console\Seeds\WithoutModelEvents;
use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    use WithoutModelEvents;

    public function run(): void
    {
        $this->call([
            AppSettingSeeder::class,
            AdminUserSeeder::class,
            CustomerSeeder::class,
            DestinationSeeder::class,
            BusSeeder::class,
        ]);
    }
}
