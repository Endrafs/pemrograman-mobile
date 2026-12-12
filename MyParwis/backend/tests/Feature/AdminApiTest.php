<?php

namespace Tests\Feature;

use App\Models\AppSetting;
use App\Models\Booking;
use App\Models\Bus;
use App\Models\Payment;
use App\Models\User;
use App\Services\BookingService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AdminApiTest extends TestCase
{
    use RefreshDatabase;

    private function makeAdmin(): User
    {
        return User::factory()->create(['role' => User::ROLE_ADMIN]);
    }

    private function makeCustomer(): User
    {
        return User::factory()->create(['role' => User::ROLE_CUSTOMER]);
    }

    private function makeBus(array $overrides = []): Bus
    {
        return Bus::create(array_merge([
            'name' => 'Rangers',
            'plate_number' => 'B 1234 MPW',
            'category' => Bus::CATEGORY_BIG_BUS,
            'capacity' => 50,
            'facilities' => ['AC', 'WiFi'],
            'description' => 'Bus nyaman.',
            'price_per_day' => 2000000,
            'status' => Bus::STATUS_ACTIVE,
            'sort_order' => 1,
        ], $overrides));
    }

    private function fakeBusPhoto(string $name = 'bus.png'): UploadedFile
    {
        $path = tempnam(sys_get_temp_dir(), 'bus').'.png';
        file_put_contents($path, base64_decode(
            'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg=='
        ));

        return new UploadedFile($path, $name, 'image/png', null, true);
    }

    private function makeBooking(User $user, Bus $bus, array $overrides = []): Booking
    {
        return app(BookingService::class)->create($user, array_merge([
            'bus_id' => $bus->id,
            'start_date' => now()->addDays(3)->toDateString(),
            'end_date' => now()->addDays(4)->toDateString(),
            'pickup_point' => 'Terminal Purabaya',
            'notes' => 'Berangkat pagi.',
        ], $overrides));
    }

    private function makePayment(Booking $booking, array $overrides = []): Payment
    {
        $booking->transitionTo(
            Booking::STATUS_WAITING_VERIFICATION,
            'Bukti pembayaran diunggah.',
        );

        return Payment::create(array_merge([
            'booking_id' => $booking->id,
            'type' => Payment::TYPE_DP,
            'amount' => $booking->dp_amount,
            'proof_path' => 'payment-proofs/dp.png',
            'status' => Payment::STATUS_UNVERIFIED,
        ], $overrides));
    }

    public function test_customer_cannot_access_admin_endpoints(): void
    {
        Sanctum::actingAs($this->makeCustomer());

        $this->getJson('/api/admin/dashboard')->assertForbidden();
        $this->getJson('/api/admin/bookings')->assertForbidden();
        $this->getJson('/api/admin/payments')->assertForbidden();
        $this->getJson('/api/admin/buses')->assertForbidden();
    }

    public function test_admin_can_view_dashboard_stats(): void
    {
        $customer = $this->makeCustomer();
        $bus = $this->makeBus();

        $paidBooking = $this->makeBooking($customer, $bus);
        $paidPayment = $this->makePayment($paidBooking);
        app(BookingService::class)->approvePayment($paidPayment, $this->makeAdmin());

        $waitingBooking = $this->makeBooking($customer, $bus, [
            'start_date' => now()->addDays(10)->toDateString(),
            'end_date' => now()->addDays(11)->toDateString(),
        ]);
        $this->makePayment($waitingBooking);

        Sanctum::actingAs($this->makeAdmin());

        $response = $this->getJson('/api/admin/dashboard')->assertOk();

        $response
            ->assertJsonPath('data.stats.total_bookings', 2)
            ->assertJsonPath('data.stats.active_bookings', 2)
            ->assertJsonPath('data.stats.pending_payments', 1)
            ->assertJsonPath('data.stats.total_buses', 1)
            ->assertJsonPath('data.stats.active_buses', 1)
            ->assertJsonPath('data.stats.maintenance_buses', 0)
            ->assertJsonPath('data.stats.inactive_buses', 0)
            ->assertJsonPath('data.stats.total_customers', 1);

        $this->assertSame(
            (float) $paidBooking->dp_amount,
            (float) $response->json('data.stats.revenue'),
        );

        $this->assertCount(2, $response->json('data.recent_bookings'));
        $this->assertCount(1, $response->json('data.pending_payments'));
        $this->assertSame(
            $customer->name,
            $response->json('data.recent_bookings.0.customer.name'),
        );
    }

    public function test_admin_can_list_and_search_all_bookings(): void
    {
        $bus = $this->makeBus();
        $rian = $this->makeCustomer();
        $sari = User::factory()->create([
            'name' => 'Sari Dewi',
            'role' => User::ROLE_CUSTOMER,
        ]);

        $this->makeBooking($rian, $bus);
        $this->makeBooking($sari, $bus, [
            'start_date' => now()->addDays(10)->toDateString(),
            'end_date' => now()->addDays(11)->toDateString(),
        ]);

        Sanctum::actingAs($this->makeAdmin());

        $this->getJson('/api/admin/bookings')
            ->assertOk()
            ->assertJsonCount(2, 'data');

        $this->getJson('/api/admin/bookings?search=Sari')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.customer.name', 'Sari Dewi');
    }

    public function test_admin_can_confirm_start_and_complete_a_booking(): void
    {
        $booking = $this->makeBooking($this->makeCustomer(), $this->makeBus());
        Sanctum::actingAs($this->makeAdmin());

        $this->postJson("/api/admin/bookings/{$booking->code}/confirm")
            ->assertOk()
            ->assertJsonPath('data.status', Booking::STATUS_CONFIRMED);

        $this->postJson("/api/admin/bookings/{$booking->code}/start-trip")
            ->assertOk()
            ->assertJsonPath('data.status', Booking::STATUS_ON_TRIP);

        $this->postJson("/api/admin/bookings/{$booking->code}/complete")
            ->assertOk()
            ->assertJsonPath('data.status', Booking::STATUS_COMPLETED);

        $this->assertNotNull($booking->refresh()->completed_at);
        $this->assertDatabaseHas('booking_status_histories', [
            'booking_id' => $booking->id,
            'status' => Booking::STATUS_COMPLETED,
        ]);
    }

    public function test_admin_can_cancel_a_pending_booking(): void
    {
        $booking = $this->makeBooking($this->makeCustomer(), $this->makeBus());
        Sanctum::actingAs($this->makeAdmin());

        $this->postJson("/api/admin/bookings/{$booking->code}/cancel", [
            'note' => 'Jadwal bentrok.',
        ])->assertOk()
            ->assertJsonPath('data.status', Booking::STATUS_CANCELLED);

        $this->assertNotNull($booking->refresh()->cancelled_at);
    }

    public function test_admin_can_list_payments_with_booking_details(): void
    {
        $customer = $this->makeCustomer();
        $booking = $this->makeBooking($customer, $this->makeBus());
        $this->makePayment($booking);
        Sanctum::actingAs($this->makeAdmin());

        $this->getJson('/api/admin/payments')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.booking.code', $booking->code)
            ->assertJsonPath('data.0.booking.customer.name', $customer->name)
            ->assertJsonPath('data.0.status', Payment::STATUS_UNVERIFIED);
    }

    public function test_admin_can_approve_a_payment(): void
    {
        $booking = $this->makeBooking($this->makeCustomer(), $this->makeBus());
        $payment = $this->makePayment($booking);
        Sanctum::actingAs($this->makeAdmin());

        $this->postJson("/api/admin/payments/{$payment->id}/approve")
            ->assertOk()
            ->assertJsonPath('data.status', Payment::STATUS_APPROVED);

        $this->assertSame(Booking::STATUS_CONFIRMED, $booking->refresh()->status);
    }

    public function test_admin_can_reject_a_payment_with_a_note(): void
    {
        $booking = $this->makeBooking($this->makeCustomer(), $this->makeBus());
        $payment = $this->makePayment($booking);
        Sanctum::actingAs($this->makeAdmin());

        $this->postJson("/api/admin/payments/{$payment->id}/reject", [
            'note' => 'Nominal tidak sesuai.',
        ])->assertOk()
            ->assertJsonPath('data.status', Payment::STATUS_REJECTED)
            ->assertJsonPath('data.note', 'Nominal tidak sesuai.');

        $this->assertSame(Booking::STATUS_PENDING, $booking->refresh()->status);
    }

    public function test_admin_can_create_update_and_delete_a_bus(): void
    {
        Sanctum::actingAs($this->makeAdmin());

        $created = $this->postJson('/api/admin/buses', [
            'name' => 'Amethyst',
            'plate_number' => 'B 7777 MPW',
            'category' => Bus::CATEGORY_BIG_BUS,
            'capacity' => 50,
            'unit_count' => 3,
            'facilities' => ['AC', 'TV'],
            'description' => 'Unit big bus.',
            'address' => 'Jl. Uji No. 1',
            'whatsapp' => '081200000001',
            'instagram' => '@amethyst',
            'email' => 'amethyst@gmail.com',
            'facebook' => 'Amethyst Trans',
            'official_link' => 'https://amethyst.example.com',
            'video_url' => 'https://youtube.com/watch?v=abc',
            'terms' => 'Harga belum termasuk tol.',
            'payment_terms' => 'DP 50% saat booking.',
            'price_per_day' => 1750000,
            'status' => Bus::STATUS_ACTIVE,
            'sort_order' => 2,
        ])->assertCreated()
            ->assertJsonPath('data.name', 'Amethyst')
            ->assertJsonPath('data.status_label', 'Aktif')
            ->assertJsonPath('data.seat_count', 50)
            ->assertJsonPath('data.unit_count', 3)
            ->assertJsonPath('data.email', 'amethyst@gmail.com')
            ->assertJsonPath('data.payment_terms', 'DP 50% saat booking.');

        $busId = $created->json('data.id');

        $this->putJson("/api/admin/buses/{$busId}", [
            'name' => 'Amethyst Reborn',
            'plate_number' => 'B 7777 MPW',
            'category' => Bus::CATEGORY_BIG_BUS,
            'capacity' => 59,
            'unit_count' => 3,
            'facilities' => ['AC', 'TV', 'Karaoke'],
            'description' => 'Unit big bus diperbarui.',
            'price_per_day' => 1800000,
            'status' => Bus::STATUS_MAINTENANCE,
            'sort_order' => 3,
        ])->assertOk()
            ->assertJsonPath('data.name', 'Amethyst Reborn')
            ->assertJsonPath('data.capacity', 59)
            ->assertJsonPath('data.seat_count', 59)
            ->assertJsonPath('data.unit_count', 3)
            ->assertJsonPath('data.status', Bus::STATUS_MAINTENANCE);

        $this->deleteJson("/api/admin/buses/{$busId}")->assertOk();

        $this->assertDatabaseMissing('buses', ['id' => $busId]);
    }

    public function test_admin_rejects_seat_count_outside_category(): void
    {
        Sanctum::actingAs($this->makeAdmin());

        $this->postJson('/api/admin/buses', [
            'name' => 'Seat Salah',
            'category' => Bus::CATEGORY_MEDIUM_BUS,
            'capacity' => 50,
            'price_per_day' => 1000000,
            'status' => Bus::STATUS_ACTIVE,
        ])->assertUnprocessable()
            ->assertJsonValidationErrors('capacity');
    }

    public function test_admin_can_upload_and_delete_bus_video(): void
    {
        Storage::fake('public');
        $bus = $this->makeBus();
        Sanctum::actingAs($this->makeAdmin());

        $uploaded = $this->post("/api/admin/buses/{$bus->id}/video", [
            'video' => UploadedFile::fake()->create('bus.mp4', 100, 'video/mp4'),
        ], ['Accept' => 'application/json'])
            ->assertCreated();

        $path = $bus->refresh()->video_path;
        $this->assertNotNull($path);
        Storage::disk('public')->assertExists($path);
        $uploaded->assertJsonPath('data.video_path', $path);
        $this->assertNotNull($uploaded->json('data.video_path_url'));

        $this->deleteJson("/api/admin/buses/{$bus->id}/video")
            ->assertOk()
            ->assertJsonPath('data.video_path', null);

        $this->assertNull($bus->refresh()->video_path);
        Storage::disk('public')->assertMissing($path);
    }

    public function test_bus_video_url_is_null_when_file_is_missing(): void
    {
        Storage::fake('public');
        $bus = $this->makeBus(['video_path' => 'bus-videos/missing.mp4']);

        $this->assertNull($bus->videoPathUrl());
    }

    public function test_google_drive_video_url_is_imported_to_local_storage(): void
    {
        Storage::fake('public');
        Http::fake([
            'drive.usercontent.google.com/*' => Http::response(
                "\x00\x00\x00\x18ftypmp42\x00\x00\x00\x00",
                200,
                ['Content-Type' => 'video/mp4'],
            ),
        ]);

        $bus = $this->makeBus([
            'video_url' => 'https://drive.google.com/file/d/1abcXYZ_-/view?usp=sharing',
        ]);

        $this->assertNotNull($bus->video_path);
        Storage::disk('public')->assertExists($bus->video_path);
        $this->assertStringEndsWith('.mp4', $bus->video_path);
        $this->assertNotNull($bus->videoPathUrl());
        Http::assertSent(fn ($request) => str_contains(
            $request->url(),
            'drive.usercontent.google.com/download?id=1abcXYZ_-',
        ));
    }

    public function test_non_video_external_url_is_not_imported(): void
    {
        Storage::fake('public');
        Http::fake();

        $bus = $this->makeBus([
            'video_url' => 'https://youtube.com/watch?v=abc',
        ]);

        $this->assertNull($bus->video_path);
        Http::assertNothingSent();
    }

    public function test_admin_can_upload_and_delete_bus_logo(): void
    {
        Storage::fake('public');
        $bus = $this->makeBus();
        Sanctum::actingAs($this->makeAdmin());

        $uploaded = $this->post("/api/admin/buses/{$bus->id}/logo", [
            'logo' => $this->fakeBusPhoto('logo.png'),
        ], ['Accept' => 'application/json'])
            ->assertCreated();

        $path = $bus->refresh()->logo_path;
        $this->assertNotNull($path);
        Storage::disk('public')->assertExists($path);
        $uploaded->assertJsonPath('data.logo_path', $path);
        $this->assertNotNull($uploaded->json('data.logo_url'));

        $this->deleteJson("/api/admin/buses/{$bus->id}/logo")
            ->assertOk()
            ->assertJsonPath('data.logo_path', null)
            ->assertJsonPath('data.logo_url', null);

        $this->assertNull($bus->refresh()->logo_path);
        Storage::disk('public')->assertMissing($path);
    }

    public function test_admin_can_upload_and_delete_bus_photos(): void
    {
        Storage::fake('public');
        $bus = $this->makeBus();
        Sanctum::actingAs($this->makeAdmin());

        $first = $this->post("/api/admin/buses/{$bus->id}/photos", [
            'photo' => $this->fakeBusPhoto('depan.png'),
        ], ['Accept' => 'application/json'])
            ->assertCreated()
            ->assertJsonCount(1, 'data.photos')
            ->assertJsonPath('data.photos.0.is_primary', true);

        $firstId = $first->json('data.photos.0.id');
        $firstPath = $bus->photos()->findOrFail($firstId)->path;
        Storage::disk('public')->assertExists($firstPath);

        // Foto pertama otomatis utama; foto kedua tidak menimpa kecuali diminta.
        $second = $this->post("/api/admin/buses/{$bus->id}/photos", [
            'photo' => $this->fakeBusPhoto('belakang.png'),
        ], ['Accept' => 'application/json'])
            ->assertCreated()
            ->assertJsonCount(2, 'data.photos');

        $secondId = $second->json('data.photos.1.id');
        $this->assertFalse(
            $bus->photos()->findOrFail($secondId)->is_primary,
        );

        $this->postJson("/api/admin/buses/{$bus->id}/photos/{$secondId}/primary")
            ->assertOk()
            ->assertJsonPath('data.photos.1.is_primary', true);

        $this->assertTrue($bus->photos()->findOrFail($secondId)->is_primary);
        $this->assertFalse($bus->photos()->findOrFail($firstId)->is_primary);

        $this->deleteJson("/api/admin/buses/{$bus->id}/photos/{$firstId}")
            ->assertOk()
            ->assertJsonCount(1, 'data.photos');

        Storage::disk('public')->assertMissing($firstPath);
        $this->assertDatabaseMissing('bus_photos', ['id' => $firstId]);
    }

    public function test_admin_cannot_delete_a_bus_with_bookings(): void
    {
        $bus = $this->makeBus();
        $this->makeBooking($this->makeCustomer(), $bus);
        Sanctum::actingAs($this->makeAdmin());

        $this->deleteJson("/api/admin/buses/{$bus->id}")
            ->assertUnprocessable();

        $this->assertDatabaseHas('buses', ['id' => $bus->id]);
    }

    public function test_admin_can_update_app_settings(): void
    {
        Sanctum::actingAs($this->makeAdmin());

        $this->putJson('/api/admin/settings', [
            'company_name' => 'MyParwis Baru',
            'tagline' => 'Tagline baru',
            'description' => 'Deskripsi baru.',
            'whatsapp' => '081299999999',
            'instagram' => 'myparwisbaru',
            'address' => 'Surabaya',
            'accent_color' => '#0EA5E9',
            'dp_percentage' => 30,
            'bank_name' => 'BCA',
            'bank_account_number' => '9876543210',
            'bank_account_name' => 'MyParwis Baru',
        ])->assertOk()
            ->assertJsonPath('data.company_name', 'MyParwis Baru')
            ->assertJsonPath('data.accent_color', '#0EA5E9')
            ->assertJsonPath('data.dp_percentage', 30)
            ->assertJsonPath('data.bank_name', 'BCA');

        $settings = AppSetting::current();
        $this->assertSame('MyParwis Baru', $settings->company_name);
        $this->assertSame('#0EA5E9', $settings->accent_color);
        $this->assertSame(30, $settings->dp_percentage);
    }

    public function test_admin_settings_rejects_invalid_accent_color(): void
    {
        Sanctum::actingAs($this->makeAdmin());

        $this->putJson('/api/admin/settings', [
            'company_name' => 'MyParwis',
            'accent_color' => 'purple',
            'dp_percentage' => 50,
        ])->assertUnprocessable()
            ->assertJsonValidationErrors('accent_color');
    }
}
