<?php

namespace App\Services;

use App\Enums\PointReason;
use App\Models\Badge;
use App\Models\User;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;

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

        // insertOrIgnore: two syncs at the same moment cannot give the same badge twice (no 500 error).
        $given = $new->filter(fn (Badge $badge) => DB::table('user_badges')->insertOrIgnore([
            'user_id' => $user->id, 'badge_id' => $badge->id, 'earned_at' => now(),
        ]) > 0);

        return $given->values();
    }

    private static function value(User $user, string $rule): int
    {
        return match ($rule) {
            // The streak the learner has now (a lost streak still has its old number saved).
            'streak_days' => Streak::current($user),
            // Points earned, so spending points in the shop does not take the badge further away.
            // (The points history, not the purchases: a shop item the admin deletes takes its purchases with it.)
            'points' => $user->points - (int) $user->pointEvents()->where('reason', PointReason::Purchase)->sum('amount'),
            'lessons_completed' => $user->lessonProgress()->where('status', 'completed')->count(),
            'words_learned' => $user->itemProgress()->where('box', '>=', 2)->count(),
            default => 0,
        };
    }
}
