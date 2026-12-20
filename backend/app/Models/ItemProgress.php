<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/**
 * Spaced repetition for one word. "box" goes up when the learner is right,
 * and the word comes back later each time.
 */
#[Fillable(['user_id', 'item_id', 'box', 'due_at', 'correct_count', 'wrong_count', 'is_favorite', 'last_seen_at'])]
class ItemProgress extends Model
{
    protected $table = 'item_progress';

    protected function casts(): array
    {
        return [
            'due_at' => 'datetime',
            'last_seen_at' => 'datetime',
            'is_favorite' => 'boolean',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function item(): BelongsTo
    {
        return $this->belongsTo(Item::class);
    }
}
