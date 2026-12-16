<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AuthApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_customer_can_register_and_receive_token(): void
    {
        $response = $this->postJson('/api/register', [
            'name' => 'Rian Pratama',
            'email' => 'rian@example.com',
            'phone' => '081234567890',
            'password' => 'password123',
            'password_confirmation' => 'password123',
            'device_name' => 'test-device',
        ]);

        $response->assertCreated()
            ->assertJsonPath('data.user.email', 'rian@example.com')
            ->assertJsonPath('data.user.role', User::ROLE_CUSTOMER)
            ->assertJsonStructure(['data' => ['token']]);

        $this->assertDatabaseHas('users', [
            'email' => 'rian@example.com',
            'role' => User::ROLE_CUSTOMER,
        ]);
    }

    public function test_customer_can_login_and_access_profile(): void
    {
        $user = User::factory()->create([
            'email' => 'rian@example.com',
            'password' => 'password123',
            'role' => User::ROLE_CUSTOMER,
        ]);

        $login = $this->postJson('/api/login', [
            'email' => 'rian@example.com',
            'password' => 'password123',
        ]);

        $login->assertOk()
            ->assertJsonPath('data.user.id', $user->id)
            ->assertJsonStructure(['data' => ['token']]);

        $token = $login->json('data.token');

        $this->withHeader('Authorization', 'Bearer '.$token)
            ->getJson('/api/me')
            ->assertOk()
            ->assertJsonPath('data.email', 'rian@example.com');
    }

    public function test_login_alias_accepts_oauth2_form_and_profile_alias(): void
    {
        $user = User::factory()->create([
            'email' => 'rian@example.com',
            'password' => 'password123',
            'role' => User::ROLE_CUSTOMER,
        ]);

        $login = $this->post('/api/auth/login', [
            'username' => 'rian@example.com',
            'password' => 'password123',
        ]);

        $login->assertOk()
            ->assertJsonPath('data.user.id', $user->id)
            ->assertJsonStructure(['data' => ['token']]);

        $token = $login->json('data.token');

        $this->withHeader('Authorization', 'Bearer '.$token)
            ->getJson('/api/users/me')
            ->assertOk()
            ->assertJsonPath('data.email', 'rian@example.com');
    }

    public function test_invalid_credentials_are_rejected(): void
    {
        User::factory()->create([
            'email' => 'rian@example.com',
            'password' => 'password123',
        ]);

        $this->postJson('/api/login', [
            'email' => 'rian@example.com',
            'password' => 'wrong-password',
        ])->assertUnprocessable()
            ->assertJsonValidationErrors('email');
    }

    public function test_authenticated_user_can_logout(): void
    {
        $user = User::factory()->create();
        Sanctum::actingAs($user);

        $this->postJson('/api/logout')->assertOk();
    }
}
