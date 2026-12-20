<?php

namespace App\Services;

use App\Models\Badge;
use App\Models\User;
use Illuminate\Support\Collection;

/**
 * Gives badges when a learner reaches them.
 */
class Badges
{
    /** @return Collection<int, Badge> the badges earned just now */
    public static function check(User $user): Collection
    {
        $earned = $user->badges()->pluck('badges.id');
        $new = Badge::where('is_active', true)->whereNotIn('id', $earned)->get()
            ->filter(fn (Badge $badge) => static::value($user, $badge->rule) >= $badge->threshold);

        foreach ($new as $badge) {
            $user->badges()->attach($badge->id, ['earned_at' => now()]);
        }

        return $new->values();
    }

    private static function value(User $user, string $rule): int
    {
        return match ($rule) {
            'streak_days' => $user->streak_days,
            'points' => $user->points,
            'lessons_completed' => $user->lessonProgress()->where('status', 'completed')->count(),
            'words_learned' => $user->itemProgress()->where('box', '>=', 2)->count(),
            default => 0,
        };
    }
}
