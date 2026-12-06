<?php

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\AdminController;
use App\Http\Controllers\Api\BookingController;
use App\Http\Controllers\Api\BusController;
use App\Http\Controllers\Api\DestinationController;
use App\Http\Controllers\Api\PaymentController;
use App\Http\Controllers\Api\SettingsController;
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

Route::get('/buses', [BusController::class, 'index']);
Route::get('/buses/{bus}', [BusController::class, 'show']);
Route::get('/buses/{bus}/availability', [BookingController::class, 'availability']);
Route::get('/destinations', [DestinationController::class, 'index']);

Route::post('/register', [AuthController::class, 'register']);
Route::post('/login', [AuthController::class, 'login']);

Route::middleware('auth:sanctum')->group(function (): void {
    Route::get('/me', [AuthController::class, 'me']);
    Route::post('/logout', [AuthController::class, 'logout']);

    Route::get('/bookings', [BookingController::class, 'index']);
    Route::post('/bookings', [BookingController::class, 'store']);
    Route::get('/bookings/{booking:code}', [BookingController::class, 'show']);
    Route::post('/bookings/{booking:code}/cancel', [BookingController::class, 'cancel']);
    Route::post('/bookings/{booking:code}/payments', [PaymentController::class, 'store']);

    Route::prefix('admin')
        ->middleware(\App\Http\Middleware\EnsureUserIsAdmin::class)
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

            Route::get('/settings', [AdminController::class, 'settings']);
            Route::put('/settings', [AdminController::class, 'updateSettings']);
        });
});
