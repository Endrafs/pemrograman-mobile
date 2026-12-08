<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\BookingResource;
use App\Http\Resources\BusResource;
use App\Http\Resources\PaymentResource;
use App\Models\AppSetting;
use App\Models\Booking;
use App\Models\Bus;
use App\Models\BusPhoto;
use App\Models\Payment;
use App\Models\User;
use App\Services\BookingService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\ValidationException;

class AdminController extends Controller
{
    public function __construct(private readonly BookingService $bookings) {}

    public function dashboard(): JsonResponse
    {
        $stats = [
            'total_bookings' => Booking::query()->count(),
            'active_bookings' => Booking::query()
                ->whereIn('status', Booking::BLOCKING_STATUSES)
                ->count(),
            'pending_payments' => Payment::query()
                ->where('status', Payment::STATUS_UNVERIFIED)
                ->count(),
            'revenue' => (float) Payment::query()
                ->where('status', Payment::STATUS_APPROVED)
                ->sum('amount'),
            'total_buses' => Bus::query()->count(),
            'active_buses' => Bus::query()
                ->where('status', Bus::STATUS_ACTIVE)
                ->count(),
            'maintenance_buses' => Bus::query()
                ->where('status', Bus::STATUS_MAINTENANCE)
                ->count(),
            'inactive_buses' => Bus::query()
                ->where('status', Bus::STATUS_INACTIVE)
                ->count(),
            'total_customers' => User::query()
                ->where('role', User::ROLE_CUSTOMER)
                ->count(),
        ];

        $recentBookings = Booking::query()
            ->with($this->bookingRelations())
            ->latest()
            ->limit(5)
            ->get();

        $pendingPayments = Payment::query()
            ->with($this->paymentRelations())
            ->where('status', Payment::STATUS_UNVERIFIED)
            ->latest()
            ->limit(5)
            ->get();

        return response()->json([
            'data' => [
                'stats' => $stats,
                'recent_bookings' => BookingResource::collection($recentBookings),
                'pending_payments' => PaymentResource::collection($pendingPayments),
            ],
        ]);
    }

    public function bookings(Request $request): AnonymousResourceCollection
    {
        $query = Booking::query()->with($this->bookingRelations());

        if ($request->filled('status')) {
            $query->where('status', $request->string('status')->toString());
        }

        if ($request->filled('search')) {
            $search = '%'.$request->string('search')->trim().'%';
            $query->where(function ($query) use ($search): void {
                $query->where('code', 'like', $search)
                    ->orWhereHas('user', fn ($user) => $user->where('name', 'like', $search))
                    ->orWhereHas('bus', fn ($bus) => $bus->where('name', 'like', $search));
            });
        }

        return BookingResource::collection($query->latest()->get());
    }

    public function showBooking(Booking $booking): BookingResource
    {
        return new BookingResource($booking->load($this->bookingRelations()));
    }

    public function confirmBooking(Request $request, Booking $booking): BookingResource
    {
        abort_unless(in_array($booking->status, [
            Booking::STATUS_PENDING,
            Booking::STATUS_WAITING_VERIFICATION,
        ], true), 422, 'Pesanan dengan status ini tidak dapat dikonfirmasi.');

        $booking->transitionTo(
            Booking::STATUS_CONFIRMED,
            'Pesanan dikonfirmasi admin.',
            $request->user()->id,
        );

        return new BookingResource($booking->refresh()->load($this->bookingRelations()));
    }

    public function startTrip(Request $request, Booking $booking): BookingResource
    {
        abort_unless(
            $booking->status === Booking::STATUS_CONFIRMED,
            422,
            'Hanya pesanan yang sudah dikonfirmasi yang dapat dimulai.',
        );

        $booking->transitionTo(
            Booking::STATUS_ON_TRIP,
            'Perjalanan dimulai.',
            $request->user()->id,
        );

        return new BookingResource($booking->refresh()->load($this->bookingRelations()));
    }

    public function completeBooking(Request $request, Booking $booking): BookingResource
    {
        abort_unless(
            $booking->status === Booking::STATUS_ON_TRIP,
            422,
            'Hanya pesanan yang sedang berjalan yang dapat diselesaikan.',
        );

        $booking->transitionTo(
            Booking::STATUS_COMPLETED,
            'Perjalanan selesai.',
            $request->user()->id,
        );

        return new BookingResource($booking->refresh()->load($this->bookingRelations()));
    }

    public function cancelBooking(Request $request, Booking $booking): BookingResource
    {
        $validated = $request->validate([
            'note' => ['nullable', 'string', 'max:500'],
        ]);

        abort_unless(
            $booking->canBeCancelled(),
            422,
            'Pesanan dengan status ini tidak dapat dibatalkan.',
        );

        $note = trim((string) ($validated['note'] ?? ''));

        $booking->transitionTo(
            Booking::STATUS_CANCELLED,
            $note !== '' ? 'Dibatalkan admin: '.$note : 'Pesanan dibatalkan admin.',
            $request->user()->id,
        );

        return new BookingResource($booking->refresh()->load($this->bookingRelations()));
    }

    public function payments(Request $request): AnonymousResourceCollection
    {
        $query = Payment::query()->with($this->paymentRelations());

        if ($request->filled('status')) {
            $query->where('status', $request->string('status')->toString());
        }

        if ($request->filled('type')) {
            $query->where('type', $request->string('type')->toString());
        }

        if ($request->filled('search')) {
            $search = '%'.$request->string('search')->trim().'%';
            $query->whereHas('booking', function ($query) use ($search): void {
                $query->where('code', 'like', $search)
                    ->orWhereHas('user', fn ($user) => $user->where('name', 'like', $search));
            });
        }

        return PaymentResource::collection($query->latest()->get());
    }

    public function approvePayment(Request $request, Payment $payment): PaymentResource
    {
        abort_unless(
            $payment->status === Payment::STATUS_UNVERIFIED,
            422,
            'Pembayaran ini sudah diproses.',
        );

        $this->bookings->approvePayment($payment, $request->user());

        return new PaymentResource(
            $payment->refresh()->load($this->paymentRelations()),
        );
    }

    public function rejectPayment(Request $request, Payment $payment): PaymentResource
    {
        $validated = $request->validate([
            'note' => ['required', 'string', 'max:500'],
        ]);

        abort_unless(
            $payment->status === Payment::STATUS_UNVERIFIED,
            422,
            'Pembayaran ini sudah diproses.',
        );

        $this->bookings->rejectPayment(
            $payment,
            $request->user(),
            $validated['note'],
        );

        return new PaymentResource(
            $payment->refresh()->load($this->paymentRelations()),
        );
    }

    public function buses(): AnonymousResourceCollection
    {
        $buses = Bus::query()
            ->with(['photos', 'primaryPhoto'])
            ->orderBy('sort_order')
            ->orderBy('name')
            ->get();

        return BusResource::collection($buses);
    }

    public function storeBus(Request $request): JsonResponse
    {
        $bus = Bus::create($this->validateBus($request));

        return (new BusResource($bus->load(['photos', 'primaryPhoto'])))
            ->response()
            ->setStatusCode(201);
    }

    public function updateBus(Request $request, Bus $bus): BusResource
    {
        $bus->update($this->validateBus($request));

        return new BusResource($bus->refresh()->load(['photos', 'primaryPhoto']));
    }

    public function destroyBus(Bus $bus): JsonResponse
    {
        abort_if(
            $bus->bookings()->exists(),
            422,
            'Armada memiliki riwayat pesanan. Ubah status menjadi nonaktif.',
        );

        $bus->photos->each(fn (BusPhoto $photo) => Storage::disk('public')->delete($photo->path));
        $bus->delete();

        return response()->json(['message' => 'Armada berhasil dihapus.']);
    }

    public function storeBusPhoto(Request $request, Bus $bus): JsonResponse
    {
        $request->validate([
            'photo' => ['required', 'file', 'image', 'mimes:jpg,jpeg,png,webp', 'max:8192'],
            'is_primary' => ['sometimes', 'boolean'],
        ], [
            'photo.required' => 'Pilih foto bus terlebih dahulu.',
            'photo.image' => 'Foto bus harus berupa gambar.',
            'photo.mimes' => 'Format foto harus JPG, PNG, atau WEBP.',
            'photo.max' => 'Ukuran foto maksimal 8 MB.',
            'photo.uploaded' => 'Foto gagal diunggah. Pastikan ukuran di bawah 8 MB.',
        ]);

        $makePrimary = $request->boolean('is_primary') || ! $bus->photos()->exists();

        if ($makePrimary) {
            $bus->photos()->update(['is_primary' => false]);
        }

        $path = $request->file('photo')->store('bus-photos', 'public');

        BusPhoto::query()->create([
            'bus_id' => $bus->id,
            'path' => $path,
            'is_primary' => $makePrimary,
            'sort_order' => ((int) $bus->photos()->max('sort_order')) + 1,
        ]);

        return (new BusResource($bus->refresh()->load(['photos', 'primaryPhoto'])))
            ->response()
            ->setStatusCode(201);
    }

    public function destroyBusPhoto(Bus $bus, BusPhoto $photo): BusResource
    {
        $this->ensurePhotoBelongsToBus($bus, $photo);

        $wasPrimary = $photo->is_primary;
        Storage::disk('public')->delete($photo->path);
        $photo->delete();

        if ($wasPrimary) {
            $bus->photos()->orderBy('sort_order')->first()?->update(['is_primary' => true]);
        }

        return new BusResource($bus->refresh()->load(['photos', 'primaryPhoto']));
    }

    public function primaryBusPhoto(Bus $bus, BusPhoto $photo): BusResource
    {
        $this->ensurePhotoBelongsToBus($bus, $photo);

        $bus->photos()->update(['is_primary' => false]);
        $photo->update(['is_primary' => true]);

        return new BusResource($bus->refresh()->load(['photos', 'primaryPhoto']));
    }

    private function ensurePhotoBelongsToBus(Bus $bus, BusPhoto $photo): void
    {
        if ($photo->bus_id !== $bus->id) {
            throw ValidationException::withMessages([
                'photo' => 'Foto tidak termasuk armada ini.',
            ]);
        }
    }

    public function settings(): JsonResponse
    {
        return response()->json([
            'data' => AppSetting::current()->toAdminArray(),
        ]);
    }

    public function updateSettings(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'company_name' => ['required', 'string', 'max:255'],
            'tagline' => ['nullable', 'string', 'max:255'],
            'description' => ['nullable', 'string'],
            'whatsapp' => ['nullable', 'string', 'max:30'],
            'instagram' => ['nullable', 'string', 'max:100'],
            'address' => ['nullable', 'string', 'max:255'],
            'accent_color' => ['required', 'string', 'regex:/^#[0-9a-fA-F]{6}$/'],
            'dp_percentage' => ['required', 'integer', 'min:1', 'max:100'],
            'bank_name' => ['nullable', 'string', 'max:100'],
            'bank_account_number' => ['nullable', 'string', 'max:50'],
            'bank_account_name' => ['nullable', 'string', 'max:255'],
        ], [
            'accent_color.regex' => 'Warna aksen harus berupa kode hex, contoh #7C3AED.',
        ]);

        $settings = AppSetting::current();
        $settings->update($validated);

        return response()->json([
            'message' => 'Pengaturan berhasil disimpan.',
            'data' => $settings->refresh()->toAdminArray(),
        ]);
    }

    private function validateBus(Request $request): array
    {
        $validated = $request->validate([
            'name' => ['required', 'string', 'max:255'],
            'plate_number' => ['nullable', 'string', 'max:30'],
            'category' => ['required', 'in:'.implode(',', array_keys(Bus::categoryLabels()))],
            'capacity' => ['required', 'integer', 'min:1', 'max:200'],
            'facilities' => ['nullable', 'array'],
            'facilities.*' => ['string', 'max:100'],
            'description' => ['nullable', 'string'],
            'price_per_day' => ['required', 'numeric', 'min:0'],
            'status' => ['required', 'in:'.implode(',', array_keys(Bus::statusLabels()))],
            'sort_order' => ['nullable', 'integer', 'min:0', 'max:9999'],
        ]);

        $validated['facilities'] = array_values(array_filter(
            $validated['facilities'] ?? [],
            fn ($facility) => trim((string) $facility) !== '',
        ));
        $validated['sort_order'] = $validated['sort_order'] ?? 0;

        return $validated;
    }

    private function bookingRelations(): array
    {
        return [
            'user',
            'bus.photos',
            'bus.primaryPhoto',
            'destination',
            'payments' => fn ($query) => $query->latest(),
            'statusHistories',
        ];
    }

    private function paymentRelations(): array
    {
        return [
            'booking.user',
            'booking.bus',
            'verifier',
        ];
    }
}
