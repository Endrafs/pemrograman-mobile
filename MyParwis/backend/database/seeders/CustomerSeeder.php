<?php

namespace Database\Seeders;

use App\Models\User;
use Illuminate\Database\Seeder;

class CustomerSeeder extends Seeder
{
    public function run(): void
    {
        User::updateOrCreate(
            ['email' => 'rian@myparwis.test'],
            [
                'name' => 'Rian Pratama',
                'phone' => '081234567890',
                'role' => User::ROLE_CUSTOMER,
                'password' => 'password',
            ],
        );
    }
}
