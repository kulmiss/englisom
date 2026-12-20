<?php

namespace App\Services;

use App\Models\Setting;
use App\Models\User;
use Illuminate\Support\Carbon;

/**
 * Hearts ("wadnaha"). One heart comes back every N minutes (set in Settings).
 * Plus learners have unlimited hearts.
 */
class Hearts
{
    public static function max(): int
    {
        return (int) Setting::get('hearts_max');
    }

    private static function refillMinutes(): int
    {
        return max(1, (int) Setting::get('heart_refill_minutes'));
    }

    /** Hearts right now, counting the ones that came back with time. */
    public static function current(User $user): int
    {
        if ($user->hasPlus()) {
            return static::max();
        }

        if ($user->hearts >= static::max() || ! $user->hearts_updated_at) {
            return min($user->hearts, static::max());
        }

        $refilled = intdiv((int) $user->hearts_updated_at->diffInMinutes(now()), static::refillMinutes());

        return min(static::max(), $user->hearts + $refilled);
    }

    public static function nextHeartAt(User $user): ?Carbon
    {
        if ($user->hasPlus() || static::current($user) >= static::max() || ! $user->hearts_updated_at) {
            return null;
        }

        $minutes = static::refillMinutes();
        $passed = (int) $user->hearts_updated_at->diffInMinutes(now());

        return $user->hearts_updated_at->copy()->addMinutes((intdiv($passed, $minutes) + 1) * $minutes);
    }

    /** Add (positive) or remove (negative) hearts. Does not save. */
    public static function change(User $user, int $amount): void
    {
        if ($user->hasPlus()) {
            return;
        }

        $now = static::current($user);
        $wasFull = $now >= static::max() || ! $user->hearts_updated_at;

        // Keep the part of the refill time that already passed.
        $clock = now();
        if (! $wasFull) {
            $minutes = static::refillMinutes();
            $steps = intdiv((int) $user->hearts_updated_at->diffInMinutes(now()), $minutes);
            $clock = $user->hearts_updated_at->copy()->addMinutes($steps * $minutes);
        }

        $user->hearts = max(0, min(static::max(), $now + $amount));
        $user->hearts_updated_at = $clock;
    }
}
