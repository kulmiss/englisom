<?php

namespace Database\Factories;

use App\Enums\ContentStatus;
use App\Enums\QuestionType;
use App\Enums\QuizDirection;
use App\Models\Lesson;
use App\Models\Question;
use Illuminate\Database\Eloquent\Factories\Factory;

/** @extends Factory<Question> */
class QuestionFactory extends Factory
{
    public function definition(): array
    {
        return [
            'lesson_id' => Lesson::factory(),
            'type' => QuestionType::MultipleChoice,
            'direction' => QuizDirection::EnglishToSomali,
            'prompt' => 'Hello',
            'options' => ['Salaan', 'Haa', 'Maya'],
            'answer' => ['Salaan'],
            'sort_order' => 0,
            'status' => ContentStatus::Published,
        ];
    }
}
