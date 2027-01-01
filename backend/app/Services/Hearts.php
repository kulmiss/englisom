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

    /**
     * Hearts at a moment (default: now), counting the ones that came back with
     * time. Offline results use the time the lesson was done.
     */
    public static function current(User $user, ?Carbon $at = null): int
    {
        $at ??= now();
        if ($user->hadPlusAt($at)) {
            return static::max();
        }

        // Never lost a heart: full, also when the admin raised the number of hearts.
        if (! $user->hearts_updated_at) {
            return static::max();
        }
        if ($user->hearts >= static::max()) {
            return static::max();
        }

        $refilled = intdiv(static::minutesSince($user, $at), static::refillMinutes());

        return min(static::max(), $user->hearts + $refilled);
    }

    public static function nextHeartAt(User $user): ?Carbon
    {
        if ($user->hasPlus() || static::current($user) >= static::max() || ! $user->hearts_updated_at) {
            return null;
        }

        $minutes = static::refillMinutes();
        $passed = static::minutesSince($user, now());

        return $user->hearts_updated_at->copy()->addMinutes((intdiv($passed, $minutes) + 1) * $minutes);
    }

    /** Minutes since the hearts last changed. 0 for a result older than that change. */
    private static function minutesSince(User $user, Carbon $at): int
    {
        return max(0, (int) $user->hearts_updated_at->diffInMinutes($at));
    }

    /** Add (positive) or remove (negative) hearts at a moment (default: now). Does not save. */
    public static function change(User $user, int $amount, ?Carbon $at = null): void
    {
        $at ??= now();
        if ($user->hadPlusAt($at)) {
            return;
        }

        $now = static::current($user, $at);
        $wasFull = $now >= static::max() || ! $user->hearts_updated_at;

        // Keep the part of the refill time that already passed.
        $clock = $user->hearts_updated_at?->gt($at) ? $user->hearts_updated_at->copy() : $at->copy();
        if (! $wasFull) {
            $minutes = static::refillMinutes();
            $steps = intdiv(static::minutesSince($user, $at), $minutes);
            $clock = $user->hearts_updated_at->copy()->addMinutes($steps * $minutes);
        }

        $user->hearts = max(0, min(static::max(), $now + $amount));
        $user->hearts_updated_at = $clock;
    }
}
