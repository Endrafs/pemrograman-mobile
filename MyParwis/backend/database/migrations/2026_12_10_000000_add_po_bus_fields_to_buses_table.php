<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('buses', function (Blueprint $table) {
            $table->unsignedInteger('unit_count')->default(1)->after('capacity');
            $table->text('address')->nullable()->after('description');
            $table->string('whatsapp', 30)->nullable()->after('address');
            $table->string('instagram', 100)->nullable()->after('whatsapp');
            $table->string('email', 255)->nullable()->after('instagram');
            $table->string('facebook', 255)->nullable()->after('email');
            $table->string('official_link', 512)->nullable()->after('facebook');
            $table->string('video_url', 512)->nullable()->after('official_link');
            $table->string('video_path', 255)->nullable()->after('video_url');
            $table->text('terms')->nullable()->after('video_path');
            $table->text('payment_terms')->nullable()->after('terms');
        });

        // Kategori lama (`premium`) dipetakan ke Big Bus agar data tidak yatim.
        DB::table('buses')
            ->whereNotIn('category', ['big_bus', 'medium_bus'])
            ->update(['category' => 'big_bus']);

        DB::table('buses')
            ->whereNull('unit_count')
            ->orWhere('unit_count', '<', 1)
            ->update(['unit_count' => 1]);
    }

    public function down(): void
    {
        Schema::table('buses', function (Blueprint $table) {
            $table->dropColumn([
                'unit_count',
                'address',
                'whatsapp',
                'instagram',
                'email',
                'facebook',
                'official_link',
                'video_url',
                'video_path',
                'terms',
                'payment_terms',
            ]);
        });
    }
};
