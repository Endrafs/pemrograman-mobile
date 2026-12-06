<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('buses', function (Blueprint $table) {
            $table->id();
            $table->string('name');
            $table->string('slug')->unique();
            $table->string('plate_number')->nullable();
            $table->string('category')->default('big_bus');
            $table->unsignedSmallInteger('capacity')->default(0);
            $table->json('facilities')->nullable();
            $table->text('description')->nullable();
            $table->decimal('price_per_day', 15, 2)->default(0);
            $table->string('status')->default('active');
            $table->unsignedInteger('sort_order')->default(0);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('buses');
    }
};
