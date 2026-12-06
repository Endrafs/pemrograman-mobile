<?php

namespace Database\Seeders;

use App\Models\User;
use Illuminate\Database\Seeder;

class AdminUserSeeder extends Seeder
{
    public function run(): void
    {
        User::updateOrCreate(
            ['email' => 'admin@myparwis.test'],
            [
                'name' => 'Administrator MyParwis',
                'phone' => '081200000001',
                'role' => User::ROLE_ADMIN,
                'password' => 'password',
            ],
        );
    }
}
