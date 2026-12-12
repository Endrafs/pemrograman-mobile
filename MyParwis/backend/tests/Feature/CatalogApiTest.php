<?php

namespace Tests\Feature;

use App\Models\Bus;
use App\Models\Destination;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class CatalogApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_public_settings_are_available(): void
    {
        $this->getJson('/api/settings')
            ->assertOk()
            ->assertJsonPath('data.company_name', 'MyParwis')
            ->assertJsonPath('data.accent_color', '#7C3AED')
            ->assertJsonStructure(['data' => ['logo_url', 'hero_url', 'dp_percentage', 'bank']]);
    }

    public function test_catalog_only_returns_active_buses(): void
    {
        Bus::create([
            'name' => 'Rangers',
            'slug' => 'rangers',
            'category' => Bus::CATEGORY_BIG_BUS,
            'capacity' => 50,
            'price_per_day' => 2000000,
            'status' => Bus::STATUS_ACTIVE,
        ]);

        Bus::create([
            'name' => 'Nonaktif',
            'slug' => 'nonaktif',
            'category' => Bus::CATEGORY_BIG_BUS,
            'capacity' => 50,
            'price_per_day' => 1000000,
            'status' => Bus::STATUS_INACTIVE,
        ]);

        $this->getJson('/api/buses')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.name', 'Rangers')
            ->assertJsonPath('data.0.price_label', 'Rp2.000.000');
    }

    public function test_destinations_only_return_active_records(): void
    {
        Destination::create([
            'name' => 'Bali',
            'slug' => 'bali',
            'additional_price' => 4000000,
            'is_active' => true,
        ]);

        Destination::create([
            'name' => 'Nonaktif',
            'slug' => 'nonaktif',
            'additional_price' => 1000000,
            'is_active' => false,
        ]);

        $this->getJson('/api/destinations')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.name', 'Bali')
            ->assertJsonPath('data.0.additional_price_label', 'Rp4.000.000');
    }

    public function test_catalog_can_be_filtered_by_category_and_price(): void
    {
        Bus::create([
            'name' => 'Rangers',
            'slug' => 'rangers',
            'category' => Bus::CATEGORY_BIG_BUS,
            'capacity' => 50,
            'price_per_day' => 2000000,
            'status' => Bus::STATUS_ACTIVE,
        ]);

        Bus::create([
            'name' => 'Amethyst',
            'slug' => 'amethyst',
            'category' => Bus::CATEGORY_MEDIUM_BUS,
            'capacity' => 30,
            'price_per_day' => 1700000,
            'status' => Bus::STATUS_ACTIVE,
        ]);

        $this->getJson('/api/buses?category=medium_bus&max_price=1800000')
            ->assertOk()
            ->assertJsonCount(1, 'data')
            ->assertJsonPath('data.0.name', 'Amethyst');
    }
}
