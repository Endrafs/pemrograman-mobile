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
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\ValidationException;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class BookingApiTest extends TestCase
{
    use RefreshDatabase;

    private function makeBus(array $overrides = []): Bus
    {
        return Bus::create(array_merge([
            'name' => 'Rangers',
            'plate_number' => 'B 1234 MPW',
            'category' => Bus::CATEGORY_BIG_BUS,
            'capacity' => 50,
            'facilities' => ['AC', 'WiFi'],
            'price_per_day' => 3500000,
            'status' => Bus::STATUS_ACTIVE,
        ], $overrides));
    }

    private function fakeProof(string $name = 'proof.png'): UploadedFile
    {
        $path = tempnam(sys_get_temp_dir(), 'proof').'.png';
        file_put_contents($path, base64_decode(
            'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg=='
        ));

        return new UploadedFile($path, $name, 'image/png', null, true);
    }

    private function makeBooking(User $user, Bus $bus, array $overrides = []): Booking
    {
        $service = app(BookingService::class);

        return $service->create($user, array_merge([
            'bus_id' => $bus->id,
            'start_date' => now()->addDays(3)->toDateString(),
            'end_date' => now()->addDays(4)->toDateString(),
            'pickup_point' => 'Terminal Purabaya',
            'notes' => 'Berangkat pagi.',
        ], $overrides));
    }

    public function test_bus_availability_can_be_checked(): void
    {
        $bus = $this->makeBus();
        $start = now()->addDays(5)->toDateString();
        $end = now()->addDays(6)->toDateString();

        $this->getJson("/api/buses/{$bus->id}/availability?start_date={$start}&end_date={$end}")
            ->assertOk()
            ->assertJsonPath('data.available', true)
            ->assertJsonPath('data.days', 2);
    }

    public function test_customer_can_create_booking_and_get_dp_calculation(): void
    {
        AppSetting::current()->update(['dp_percentage' => 50]);
        $user = User::factory()->create();
        $bus = $this->makeBus(['price_per_day' => 3500000]);
        Sanctum::actingAs($user);

        $response = $this->postJson('/api/bookings', [
            'bus_id' => $bus->id,
            'start_date' => now()->addDays(3)->toDateString(),
            'end_date' => now()->addDays(5)->toDateString(),
            'pickup_point' => 'Terminal Purabaya',
        ]);

        $response->assertCreated()
            ->assertJsonPath('data.days', 3)
            ->assertJsonPath('data.total_price', 10500000)
            ->assertJsonPath('data.dp_percentage', 50)
            ->assertJsonPath('data.dp_amount', 5250000)
            ->assertJsonPath('data.remaining_amount', 5250000)
            ->assertJsonPath('data.status', Booking::STATUS_PENDING)
            ->assertJsonPath('data.next_payment_type', Payment::TYPE_DP);

        $this->assertDatabaseHas('bookings', [
            'user_id' => $user->id,
            'bus_id' => $bus->id,
            'days' => 3,
            'status' => Booking::STATUS_PENDING,
        ]);

        $this->assertDatabaseHas('booking_status_histories', [
            'status' => Booking::STATUS_PENDING,
        ]);
    }

    public function test_booking_is_rejected_when_bus_is_already_booked(): void
    {
        $user = User::factory()->create();
        $bus = $this->makeBus();
        $this->makeBooking($user, $bus, [
            'start_date' => now()->addDays(10)->toDateString(),
            'end_date' => now()->addDays(12)->toDateString(),
        ]);

        Sanctum::actingAs($user);

        $this->postJson('/api/bookings', [
            'bus_id' => $bus->id,
            'start_date' => now()->addDays(11)->toDateString(),
            'end_date' => now()->addDays(13)->toDateString(),
            'pickup_point' => 'Terminal Purabaya',
        ])->assertUnprocessable()
            ->assertJsonValidationErrors('start_date');
    }

    public function test_customer_can_upload_dp_proof_and_booking_moves_to_waiting_verification(): void
    {
        Storage::fake('public');
        $user = User::factory()->create();
        $bus = $this->makeBus();
        $booking = $this->makeBooking($user, $bus);
        Sanctum::actingAs($user);

        $response = $this->post("/api/bookings/{$booking->code}/payments", [
            'type' => Payment::TYPE_DP,
            'proof' => $this->fakeProof('dp.png'),
            'note' => 'Transfer dari BCA.',
        ], ['Accept' => 'application/json']);

        $response->assertCreated()
            ->assertJsonPath('data.payment.type', Payment::TYPE_DP)
            ->assertJsonPath('data.payment.status', Payment::STATUS_UNVERIFIED)
            ->assertJsonPath('data.booking.status', Booking::STATUS_WAITING_VERIFICATION);

        $payment = Payment::firstOrFail();
        $this->assertSame((float) $booking->dp_amount, (float) $payment->amount);
        Storage::disk('public')->assertExists($payment->proof_path);
    }

    public function test_settlement_requires_approved_dp(): void
    {
        Storage::fake('public');
        $user = User::factory()->create();
        $booking = $this->makeBooking($user, $this->makeBus());
        Sanctum::actingAs($user);

        $this->post("/api/bookings/{$booking->code}/payments", [
            'type' => Payment::TYPE_SETTLEMENT,
            'proof' => $this->fakeProof('settlement.png'),
        ], ['Accept' => 'application/json'])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('type');
    }

    public function test_customer_cannot_view_another_customers_booking(): void
    {
        $owner = User::factory()->create();
        $other = User::factory()->create();
        $booking = $this->makeBooking($owner, $this->makeBus());

        Sanctum::actingAs($other);

        $this->getJson("/api/bookings/{$booking->code}")->assertForbidden();
    }

    public function test_admin_approval_of_dp_confirms_booking(): void
    {
        Storage::fake('public');
        $customer = User::factory()->create();
        $admin = User::factory()->create(['role' => User::ROLE_ADMIN]);
        $booking = $this->makeBooking($customer, $this->makeBus());

        $payment = app(BookingService::class)->registerPayment(
            $booking,
            Payment::TYPE_DP,
            $this->fakeProof('dp.png'),
            null,
            $customer->id,
        );

        app(BookingService::class)->approvePayment($payment, $admin);

        $this->assertSame(Payment::STATUS_APPROVED, $payment->refresh()->status);
        $this->assertSame(Booking::STATUS_CONFIRMED, $booking->refresh()->status);
        $this->assertSame(Payment::TYPE_SETTLEMENT, $booking->nextPaymentType());
    }

    public function test_booking_with_approved_dp_cannot_be_cancelled(): void
    {
        Storage::fake('public');
        $customer = User::factory()->create();
        $admin = User::factory()->create(['role' => User::ROLE_ADMIN]);
        $booking = $this->makeBooking($customer, $this->makeBus());

        $payment = app(BookingService::class)->registerPayment(
            $booking,
            Payment::TYPE_DP,
            $this->fakeProof('dp.png'),
            null,
            $customer->id,
        );
        app(BookingService::class)->approvePayment($payment, $admin);

        $this->expectException(ValidationException::class);

        app(BookingService::class)->cancel($booking->refresh(), $customer->id);
    }

    public function test_customer_can_cancel_pending_booking(): void
    {
        $user = User::factory()->create();
        $booking = $this->makeBooking($user, $this->makeBus());
        Sanctum::actingAs($user);

        $this->postJson("/api/bookings/{$booking->code}/cancel")
            ->assertOk()
            ->assertJsonPath('data.status', Booking::STATUS_CANCELLED);

        $this->assertNotNull($booking->refresh()->cancelled_at);
    }
}
