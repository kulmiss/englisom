<?php

namespace App\Models;

use App\Models\Concerns\LogsAdminActivity;
use Carbon\CarbonInterface;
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

    /** The event that counts now (the biggest multiplier), or null. */
    public static function current(): ?self
    {
        return static::where('starts_at', '<=', now())->where('ends_at', '>', now())
            ->orderByDesc('multiplier')->orderByDesc('ends_at')->first();
    }

    /** The multiplier at a time, or right now (1 when there is no event). */
    public static function currentMultiplier(?CarbonInterface $at = null): int
    {
        $at ??= now();

        return (int) (static::where('starts_at', '<=', $at)->where('ends_at', '>', $at)->max('multiplier') ?? 1);
    }
}
