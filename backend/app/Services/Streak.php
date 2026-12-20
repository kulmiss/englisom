<?php

namespace App\Services;

use App\Models\User;
use Illuminate\Support\Carbon;

/**
 * Daily streak. A day counts in the learner's own time zone
 * (the streak resets at their local midnight).
 */
class Streak
{
    public static function today(User $user): Carbon
    {
        return now($user->timezone ?: config('app.timezone'))->startOfDay();
    }

    /** The streak shown in the app: 0 if the learner missed a day (and has no freeze). */
    public static function current(User $user): int
    {
        if (! $user->last_streak_date) {
            return 0;
        }

        $missedDays = static::missedDays($user, static::today($user));

        return $missedDays <= $user->streak_freezes ? $user->streak_days : 0;
    }

    /** True for 24 hours after a streak was lost: it can be bought back. */
    public static function canRepair(User $user): bool
    {
        return $user->streak_days > 0
            && $user->last_streak_date !== null
            && static::current($user) === 0
            && static::missedDays($user, static::today($user)) === 1 + $user->streak_freezes;
    }

    /** Repair: act as if the learner was active yesterday. Does not save. */
    public static function repair(User $user): void
    {
        $user->last_streak_date = static::today($user)->subDay();
    }

    /**
     * Count a day of learning. Returns true when this is the first
     * activity of that day (so the streak went up). Does not save.
     */
    public static function registerActivity(User $user, Carbon $localDay): bool
    {
        $day = $localDay->copy()->startOfDay();
        $last = $user->last_streak_date?->copy()->startOfDay();

        if ($last && $day->lte($last)) {
            return false; // already counted (or an old offline result)
        }

        $missedDays = $last ? static::missedDays($user, $day) : null;

        if ($missedDays === null) {
            $user->streak_days = 1;
        } elseif ($missedDays <= $user->streak_freezes) {
            $user->streak_freezes -= $missedDays;
            $user->streak_days += 1;
        } else {
            $user->streak_days = 1;
        }

        $user->last_streak_date = $day->toDateString();
        $user->longest_streak = max($user->longest_streak, $user->streak_days);

        return true;
    }

    /** Whole days with no learning between the last active day and $day. */
    private static function missedDays(User $user, Carbon $day): int
    {
        $last = Carbon::parse($user->last_streak_date->toDateString(), $day->getTimezone());

        return max(0, (int) $last->diffInDays($day->copy()->startOfDay()) - 1);
    }
}
