<?php

namespace Database\Factories;

use App\Enums\ContentStatus;
use App\Models\Lesson;
use App\Models\Unit;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<Lesson> */
class LessonFactory extends Factory
{
    public function definition(): array
    {
        return [
            'unit_id' => Unit::factory(),
            'title' => $this->faker->words(2, true),
            'sort_order' => 0,
            'status' => ContentStatus::Published,
            'is_premium' => false,
        ];
    }
}
