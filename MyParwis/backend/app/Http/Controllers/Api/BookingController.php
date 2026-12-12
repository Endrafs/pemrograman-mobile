<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Api\StoreBookingRequest;
use App\Http\Resources\BookingResource;
use App\Models\Booking;
use App\Models\Bus;
use App\Services\BookingService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\AnonymousResourceCollection;
use Illuminate\Support\Carbon;
use Illuminate\Validation\ValidationException;

class BookingController extends Controller
{
    public function __construct(private readonly BookingService $bookings) {}

    public function index(Request $request): AnonymousResourceCollection
    {
        $bookings = $request->user()
            ->bookings()
            ->with($this->relations())
            ->when($request->filled('status'), fn ($query) => $query->where('status', $request->string('status')))
            ->latest()
            ->get();

        return BookingResource::collection($bookings);
    }

    public function store(StoreBookingRequest $request): JsonResponse
    {
        $booking = $this->bookings->create($request->user(), $request->validated());

        return (new BookingResource($booking->load($this->relations())))
            ->response()
            ->setStatusCode(201);
    }

    public function show(Request $request, Booking $booking): BookingResource
    {
        $this->authorizeOwner($request, $booking);

        return new BookingResource($booking->load($this->relations()));
    }

    public function availability(Request $request, Bus $bus): JsonResponse
    {
        abort_unless($bus->status === Bus::STATUS_ACTIVE, 404);

        $validated = $request->validate([
            'start_date' => ['required', 'date'],
            'end_date' => ['required', 'date', 'after_or_equal:start_date'],
        ], [
            'start_date.required' => 'Tanggal mulai wajib diisi.',
            'end_date.required' => 'Tanggal selesai wajib diisi.',
            'end_date.after_or_equal' => 'Tanggal selesai tidak boleh sebelum tanggal mulai.',
        ]);

        $start = Carbon::parse($validated['start_date'])->startOfDay();
        $end = Carbon::parse($validated['end_date'])->startOfDay();
        $summary = $this->bookings->availabilitySummary($bus, $start, $end);

        return response()->json([
            'data' => [
                'bus_id' => $bus->id,
                'start_date' => $start->toDateString(),
                'end_date' => $end->toDateString(),
                'days' => (int) $start->diffInDays($end) + 1,
                ...$summary,
            ],
        ]);
    }

    public function cancel(Request $request, Booking $booking): BookingResource
    {
        $this->authorizeOwner($request, $booking);

        try {
            $booking = $this->bookings->cancel($booking, $request->user()->id);
        } catch (ValidationException $exception) {
            abort(422, $exception->getMessage());
        }

        return new BookingResource($booking->load($this->relations()));
    }

    private function authorizeOwner(Request $request, Booking $booking): void
    {
        abort_unless($booking->user_id === $request->user()->id, 403, 'Pesanan ini bukan milik Anda.');
    }

    private function relations(): array
    {
        return [
            'bus.photos',
            'bus.primaryPhoto',
            'destination',
            'payments' => fn ($query) => $query->latest(),
            'statusHistories',
        ];
    }
}
