<?php

namespace Database\Factories;

use App\Enums\ContentStatus;
use App\Models\Level;
use App\Models\Unit;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<Unit> */
class UnitFactory extends Factory
{
    public function definition(): array
    {
        return [
            'level_id' => Level::factory(),
            'title' => $this->faker->words(2, true),
            'sort_order' => 0,
            'status' => ContentStatus::Published,
            'is_premium' => false,
        ];
    }
}
