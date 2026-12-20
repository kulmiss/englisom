<?php

namespace App\Models;

use App\Models\Concerns\LogsAdminActivity;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;

/**
 * A double-points event between starts_at and ends_at.
 */
#[Fillable(['title', 'multiplier', 'starts_at', 'ends_at'])]
class PointBoost extends Model
{
    use LogsAdminActivity;

    protected function casts(): array
    {
        return [
            'starts_at' => 'datetime',
            'ends_at' => 'datetime',
        ];
    }

    /** The multiplier right now (1 when there is no event). */
    public static function currentMultiplier(): int
    {
        return (int) (static::where('starts_at', '<=', now())->where('ends_at', '>', now())->max('multiplier') ?? 1);
    }
}
