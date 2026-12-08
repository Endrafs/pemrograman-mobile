<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('payments', function (Blueprint $table) {
            $table->string('provider')->default('manual')->after('amount');
            $table->string('provider_order_id')->nullable()->unique()->after('provider');
            $table->string('snap_token')->nullable()->after('provider_order_id');
            $table->text('snap_redirect_url')->nullable()->after('snap_token');
            $table->timestamp('paid_at')->nullable()->after('verified_at');
        });

        // Pembayaran Midtrans tidak memiliki bukti transfer manual.
        Schema::table('payments', function (Blueprint $table) {
            $table->string('proof_path')->nullable()->change();
        });
    }

    public function down(): void
    {
        Schema::table('payments', function (Blueprint $table) {
            $table->dropUnique(['provider_order_id']);
            $table->dropColumn([
                'provider',
                'provider_order_id',
                'snap_token',
                'snap_redirect_url',
                'paid_at',
            ]);
        });

        Schema::table('payments', function (Blueprint $table) {
            $table->string('proof_path')->nullable(false)->change();
        });
    }
};
