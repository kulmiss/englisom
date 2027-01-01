<?php

namespace App\Models;

use App\Enums\ContentStatus;
use App\Enums\QuestionType;
use App\Enums\QuizDirection;
use App\Models\Concerns\HasPublishStatus;
use App\Models\Concerns\HidesWhenDeleted;
use App\Models\Concerns\LogsAdminActivity;
use App\Models\Concerns\SortsLast;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/**
 * A quiz question. It belongs to a lesson, or to a unit (for the unit test).
 */
#[Fillable([
    'unit_id', 'lesson_id', 'item_id', 'type', 'direction', 'prompt', 'options', 'answer',
    'explanation_so', 'audio_path', 'sort_order', 'status',
])]
class Question extends Model
{
    use HasFactory, HasPublishStatus, HidesWhenDeleted, LogsAdminActivity, SortsLast;

    protected function casts(): array
    {
        return [
            'type' => QuestionType::class,
            'direction' => QuizDirection::class,
            'status' => ContentStatus::class,
            'options' => 'array',
            'answer' => 'array',
        ];
    }

    public function unit(): BelongsTo
    {
        return $this->belongsTo(Unit::class);
    }

    public function lesson(): BelongsTo
    {
        return $this->belongsTo(Lesson::class);
    }

    public function item(): BelongsTo
    {
        return $this->belongsTo(Item::class);
    }

    /** @return array<string, mixed> */
    protected function sortGroup(): array
    {
        return $this->lesson_id ? ['lesson_id' => $this->lesson_id] : ['unit_id' => $this->unit_id, 'lesson_id' => null];
    }
}
