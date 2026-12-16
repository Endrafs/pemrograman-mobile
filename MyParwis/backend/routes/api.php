<?php

use App\Http\Controllers\Api\AdminController;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\BookingController;
use App\Http\Controllers\Api\BusController;
use App\Http\Controllers\Api\DestinationController;
use App\Http\Controllers\Api\PaymentController;
use App\Http\Controllers\Api\SettingsController;
use App\Http\Middleware\EnsureUserIsAdmin;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Route;

Route::get('/health', function () {
    try {
        DB::connection()->getPdo();

        return response()->json([
            'status' => 'ok',
            'app' => config('app.name'),
            'database' => 'connected',
            'time' => now()->toIso8601String(),
        ]);
    } catch (Throwable $exception) {
        return response()->json([
            'status' => 'error',
            'app' => config('app.name'),
            'database' => 'disconnected',
            'message' => config('app.debug')
                ? $exception->getMessage()
                : 'Database tidak dapat dihubungi.',
        ], 503);
    }
});

Route::get('/settings', [SettingsController::class, 'show']);

// Webhook Midtrans tidak memakai token pengguna. Keaslian permintaan
// diverifikasi dari signature_key di dalam payload.
Route::post('/payments/midtrans/notification', [PaymentController::class, 'notification']);

Route::get('/buses', [BusController::class, 'index']);
Route::get('/buses/{bus}', [BusController::class, 'show']);
Route::get('/buses/{bus}/availability', [BookingController::class, 'availability']);
Route::get('/destinations', [DestinationController::class, 'index']);

Route::post('/register', [AuthController::class, 'register']);
Route::post('/login', [AuthController::class, 'login']);

// Alias pertemuan 10. FastAPI memakai JWT; Laravel tetap memakai Sanctum,
// tetapi path-nya dibuat sama supaya aplikasi Flutter tidak gagal ketika
// alamat server mengarah ke Laravel (port 80) alih-alih FastAPI (port 8000).
Route::post('/auth/register', [AuthController::class, 'register']);
Route::post('/auth/login', [AuthController::class, 'login']);

Route::middleware('auth:sanctum')->group(function (): void {
    Route::get('/me', [AuthController::class, 'me']);
    Route::post('/logout', [AuthController::class, 'logout']);
    Route::get('/auth/me', [AuthController::class, 'me']);
    Route::post('/auth/logout', [AuthController::class, 'logout']);
    Route::get('/users/me', [AuthController::class, 'me']);

    Route::get('/bookings', [BookingController::class, 'index']);
    Route::post('/bookings', [BookingController::class, 'store']);
    Route::get('/bookings/{booking:code}', [BookingController::class, 'show']);
    Route::post('/bookings/{booking:code}/cancel', [BookingController::class, 'cancel']);
    Route::post('/bookings/{booking:code}/payments', [PaymentController::class, 'store']);
    Route::post('/bookings/{booking:code}/payments/snap', [PaymentController::class, 'createSnap']);
    Route::post('/bookings/{booking:code}/payments/{payment}/simulate', [PaymentController::class, 'simulate']);
    Route::post('/bookings/{booking:code}/payments/{payment}/sync', [PaymentController::class, 'sync']);

    Route::prefix('admin')
        ->middleware(EnsureUserIsAdmin::class)
        ->group(function (): void {
            Route::get('/dashboard', [AdminController::class, 'dashboard']);

            Route::get('/bookings', [AdminController::class, 'bookings']);
            Route::get('/bookings/{booking:code}', [AdminController::class, 'showBooking']);
            Route::post('/bookings/{booking:code}/confirm', [AdminController::class, 'confirmBooking']);
            Route::post('/bookings/{booking:code}/start-trip', [AdminController::class, 'startTrip']);
            Route::post('/bookings/{booking:code}/complete', [AdminController::class, 'completeBooking']);
            Route::post('/bookings/{booking:code}/cancel', [AdminController::class, 'cancelBooking']);

            Route::get('/payments', [AdminController::class, 'payments']);
            Route::post('/payments/{payment}/approve', [AdminController::class, 'approvePayment']);
            Route::post('/payments/{payment}/reject', [AdminController::class, 'rejectPayment']);

            Route::get('/buses', [AdminController::class, 'buses']);
            Route::post('/buses', [AdminController::class, 'storeBus']);
            Route::put('/buses/{bus}', [AdminController::class, 'updateBus']);
            Route::delete('/buses/{bus}', [AdminController::class, 'destroyBus']);
            Route::post('/buses/{bus}/photos', [AdminController::class, 'storeBusPhoto']);
            Route::delete('/buses/{bus}/photos/{photo}', [AdminController::class, 'destroyBusPhoto']);
            Route::post('/buses/{bus}/photos/{photo}/primary', [AdminController::class, 'primaryBusPhoto']);
            Route::post('/buses/{bus}/video', [AdminController::class, 'storeBusVideo']);
            Route::delete('/buses/{bus}/video', [AdminController::class, 'destroyBusVideo']);
            Route::post('/buses/{bus}/logo', [AdminController::class, 'storeBusLogo']);
            Route::delete('/buses/{bus}/logo', [AdminController::class, 'destroyBusLogo']);

            Route::get('/settings', [AdminController::class, 'settings']);
            Route::put('/settings', [AdminController::class, 'updateSettings']);
        });
});
