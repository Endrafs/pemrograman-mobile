<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class FilamentAdminTest extends TestCase
{
    use RefreshDatabase;

    public function test_login_page_renders(): void
    {
        $this->get('/admin/login')->assertOk();
    }

    public function test_admin_can_open_filament_resources(): void
    {
        $admin = User::factory()->create(['role' => User::ROLE_ADMIN]);

        $this->actingAs($admin);

        foreach ([
            '/admin',
            '/admin/buses/buses',
            '/admin/buses/buses/create',
            '/admin/bookings/bookings',
            '/admin/payments/payments',
            '/admin/destinations/destinations',
            '/admin/app-settings/app-settings',
        ] as $url) {
            $this->get($url)->assertOk();
        }
    }

    public function test_customer_cannot_open_admin_panel(): void
    {
        $customer = User::factory()->create(['role' => User::ROLE_CUSTOMER]);

        $this->actingAs($customer)
            ->get('/admin')
            ->assertForbidden();
    }
}
