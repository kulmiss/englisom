<?php

namespace App\Models;

use App\Enums\AttemptKind;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable(['user_id', 'client_id', 'kind', 'lesson_id', 'unit_id', 'correct', 'total', 'score', 'points', 'hearts_change', 'finished_at'])]
class LessonAttempt extends Model
{
    protected function casts(): array
    {
        return [
            'kind' => AttemptKind::class,
            'finished_at' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function lesson(): BelongsTo
    {
        return $this->belongsTo(Lesson::class);
    }
}
