<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable(['user_id', 'date', 'points', 'lessons_completed', 'used_freeze'])]
class DailyActivity extends Model
{
    protected $table = 'daily_activity';

    protected function casts(): array
    {
        return [
            'date' => 'date',
            'used_freeze' => 'boolean',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
