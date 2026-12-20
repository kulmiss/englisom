<?php

namespace App\Services;

use App\Models\ItemProgress;
use App\Models\User;

/**
 * Simple spaced repetition (Leitner boxes). Each right answer moves the word
 * to the next box, and it comes back later. A wrong answer moves it back.
 */
class SpacedRepetition
{
    /** Days until review, for box 0, 1, 2 ... */
    public const INTERVALS = [0, 1, 3, 7, 14, 30, 60, 120];

    public static function answer(User $user, int $itemId, bool $correct): void
    {
        $progress = ItemProgress::firstOrNew(['user_id' => $user->id, 'item_id' => $itemId]);

        $box = (int) $progress->box;
        $box = $correct ? min($box + 1, count(self::INTERVALS) - 1) : max(1, intdiv($box, 2));

        $progress->box = $box;
        $progress->due_at = now()->addDays(self::INTERVALS[$box]);
        $progress->last_seen_at = now();
        $correct ? $progress->correct_count++ : $progress->wrong_count++;
        $progress->save();
    }
}
