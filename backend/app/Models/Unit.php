<?php

namespace App\Models;

use App\Enums\ContentStatus;
use App\Models\Concerns\HasPublishStatus;
use App\Models\Concerns\HidesWhenDeleted;
use App\Models\Concerns\LogsAdminActivity;
use App\Models\Concerns\SortsLast;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

#[Fillable([
    'level_id', 'title', 'title_so', 'description_so', 'grammar_tip_so', 'learning_reasons',
    'image_path', 'pass_mark', 'sort_order', 'status', 'is_premium',
])]
class Unit extends Model
{
    use HasFactory, HasPublishStatus, HidesWhenDeleted, LogsAdminActivity, SortsLast;

    protected function contentInside(): array
    {
        return ['lessons', 'questions'];
    }

    protected function casts(): array
    {
        return [
            'status' => ContentStatus::class,
            'learning_reasons' => 'array',
            'is_premium' => 'boolean',
            'first_published_at' => 'datetime',
            'plus_since' => 'datetime',
        ];
    }

    public function level(): BelongsTo
    {
        return $this->belongsTo(Level::class);
    }

    public function lessons(): HasMany
    {
        return $this->hasMany(Lesson::class)->orderBy('sort_order');
    }

    /** Questions for the unit test (skip test). */
    public function questions(): HasMany
    {
        return $this->hasMany(Question::class)->orderBy('sort_order');
    }

    /** @return array<string, mixed> */
    protected function sortGroup(): array
    {
        return ['level_id' => $this->level_id];
    }
}
