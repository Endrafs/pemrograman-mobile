<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('app_settings', function (Blueprint $table) {
            $table->id();
            $table->string('company_name')->default('MyParwis');
            $table->string('tagline')->default('Sewa Bus Pariwisata Nyaman & Terpercaya');
            $table->text('description')->nullable();
            $table->string('logo_path')->nullable();
            $table->string('hero_path')->nullable();
            $table->string('whatsapp')->nullable();
            $table->string('instagram')->nullable();
            $table->string('address')->nullable();
            $table->string('accent_color', 7)->default('#7C3AED');
            $table->unsignedTinyInteger('dp_percentage')->default(50);
            $table->string('bank_name')->nullable();
            $table->string('bank_account_number')->nullable();
            $table->string('bank_account_name')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('app_settings');
    }
};
