<?php

namespace Database\Factories;

use App\Enums\ContentStatus;
use App\Enums\ItemType;
use App\Models\Item;
use App\Models\Lesson;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<Item> */
class ItemFactory extends Factory
{
    public function definition(): array
    {
        return [
            'lesson_id' => Lesson::factory(),
            'type' => ItemType::Word,
            'english' => $this->faker->word(),
            'somali' => $this->faker->word(),
            'sort_order' => 0,
            'status' => ContentStatus::Published,
            'is_premium' => false,
        ];
    }
}
