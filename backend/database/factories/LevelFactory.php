<?php

namespace Database\Factories;

use App\Enums\ContentStatus;
use App\Models\Level;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<Level> */
class LevelFactory extends Factory
{
    public function definition(): array
    {
        return [
            'code' => strtoupper($this->faker->unique()->bothify('?#')),
            'title' => $this->faker->words(2, true),
            'sort_order' => 0,
            'status' => ContentStatus::Published,
        ];
    }
}
