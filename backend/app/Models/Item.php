<?php

namespace App\Models;

use App\Enums\ContentStatus;
use App\Enums\ItemType;
use App\Models\Concerns\HasPublishStatus;
use App\Models\Concerns\HidesWhenDeleted;
use App\Models\Concerns\LogsAdminActivity;
use App\Models\Concerns\SortsLast;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/**
 * A word or phrase that the learner studies.
 */
#[Fillable([
    'lesson_id', 'type', 'english', 'somali', 'pronunciation_so', 'example_en', 'example_so',
    'audio_path', 'audio_slow_path', 'example_audio_path', 'image_path', 'sort_order', 'status', 'is_premium',
])]
class Item extends Model
{
    use HasFactory, HasPublishStatus, HidesWhenDeleted, LogsAdminActivity, SortsLast;

    protected function casts(): array
    {
        return [
            'type' => ItemType::class,
            'status' => ContentStatus::class,
            'is_premium' => 'boolean',
            'first_published_at' => 'datetime',
            'plus_since' => 'datetime',
        ];
    }

    public function lesson(): BelongsTo
    {
        return $this->belongsTo(Lesson::class);
    }

    /** @return array<string, mixed> */
    protected function sortGroup(): array
    {
        return ['lesson_id' => $this->lesson_id];
    }
}
