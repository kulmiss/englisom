<?php

namespace App\Services;

use App\Models\ItemProgress;
use App\Models\User;
use Illuminate\Support\Carbon;

/**
 * Simple spaced repetition (Leitner boxes). Each right answer moves the word
 * to the next box, and it comes back later. A wrong answer moves it back.
 */
class SpacedRepetition
{
    /** Days until review, for box 0, 1, 2 ... */
    public const INTERVALS = [0, 1, 3, 7, 14, 30, 60, 120];

    /** $at: when the learner answered (offline results arrive later). */
    public static function answer(User $user, int $itemId, bool $correct, Carbon $at): void
    {
        $progress = ItemProgress::firstOrNew(['user_id' => $user->id, 'item_id' => $itemId]);

        $box = (int) $progress->box;
        $box = $correct ? min($box + 1, count(self::INTERVALS) - 1) : max(1, intdiv($box, 2));

        $progress->box = $box;
        // An old result that arrives late must not move a newer date back.
        $seenAt = $progress->last_seen_at?->gt($at) ? $progress->last_seen_at : $at;
        $progress->due_at = $seenAt->copy()->addDays(self::INTERVALS[$box]);
        $progress->last_seen_at = $seenAt;
        $correct ? $progress->correct_count++ : $progress->wrong_count++;
        $progress->save();
    }
}
