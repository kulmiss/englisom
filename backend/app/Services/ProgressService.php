<?php

namespace App\Services;

use App\Enums\AttemptKind;
use App\Enums\LessonStatus;
use App\Enums\PointReason;
use App\Models\DailyActivity;
use App\Models\Item;
use App\Models\ItemProgress;
use App\Models\Lesson;
use App\Models\LessonAttempt;
use App\Models\LessonProgress;
use App\Models\PointBoost;
use App\Models\Setting;
use App\Models\Unit;
use App\Models\UnitProgress;
use App\Models\User;
use Illuminate\Support\Carbon;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

/**
 * Saves a finished lesson, review or unit test from the app.
 * The server decides the points, so the app cannot cheat.
 */
class ProgressService
{
    /**
     * Results older than this are kept (progress and review schedule) but earn
     * no points, no streak day and no hearts. Short, so a learner can't
     * invent a streak with back-dated results.
     */
    public const MAX_OFFLINE_DAYS = 2;

    /** A lesson may have up to this many answers per question (wrong ones repeat). */
    public const ANSWERS_PER_QUESTION = 2;

    /** Practice gives back a heart only with this many due words... */
    public const REVIEW_MIN_WORDS_FOR_HEART = 3;

    /** ...and at most this many times a day. */
    public const REVIEW_HEARTS_PER_DAY = 5;

    /**
     * @param  array{client_id: string, kind: string, lesson_id?: ?int, unit_id?: ?int, answers: array<int, array{item_id?: ?int, correct: bool}>, finished_at: string}  $data
     * @return array{attempt: LessonAttempt, points: int, duplicate: bool, unit_test_passed: ?bool, out_of_hearts: bool}
     */
    public function record(User $user, array $data): array
    {
        return DB::transaction(function () use ($user, $data) {
            $user = User::lockForUpdate()->findOrFail($user->id);

            $existing = LessonAttempt::where('user_id', $user->id)->where('client_id', $data['client_id'])->first();
            if ($existing) {
                return ['attempt' => $existing, 'points' => $existing->points, 'duplicate' => true, 'unit_test_passed' => null, 'out_of_hearts' => false];
            }

            $kind = AttemptKind::from($data['kind']);
            // A lesson the learner quit (or ran out of hearts in): it still costs
            // hearts for wrong answers, but gives no points, no streak and no progress.
            $abandoned = $kind === AttemptKind::Lesson && ! empty($data['abandoned']);
            $finishedAt = $this->finishedAt($data['finished_at']);
            [$lesson, $unit] = $this->content($user, $kind, $data, $finishedAt);

            $recent = $finishedAt->gt(now()->subDays(self::MAX_OFFLINE_DAYS));
            $localDay = $finishedAt->copy()->setTimezone($user->timezone ?: config('app.timezone'));

            // A lesson needs a heart, counted at the time it was done. The lesson and
            // its words are still saved (an honest phone can count a little
            // differently), but it earns no points and no streak.
            $outOfHearts = $recent && $kind === AttemptKind::Lesson && ! $abandoned
                && Hearts::current($user, $finishedAt) === 0;
            $earns = ! $abandoned && ! $outOfHearts;

            $answers = $this->checkedAnswers($user, $kind, $lesson, $unit, collect($data['answers']), $finishedAt);
            $total = $answers->count();
            $correct = $answers->where('correct', true)->count();
            $score = $this->score($answers);

            // Words: spaced repetition (once per word per attempt).
            foreach ($answers->filter(fn ($a) => ! empty($a['item_id']))->groupBy('item_id') as $itemId => $tries) {
                SpacedRepetition::answer($user, (int) $itemId, (bool) $tries->every('correct'), $finishedAt);
            }

            // Points.
            $points = $recent && $earns ? $this->points($user, $kind, $lesson, $unit, $answers, $localDay, $finishedAt) : 0;

            // Lesson and unit progress.
            $unitTestPassed = null;
            if ($kind === AttemptKind::Lesson && ! $abandoned) {
                $this->saveLessonProgress($user, $lesson, $score, $finishedAt);
            }
            if ($kind === AttemptKind::UnitTest) {
                $unitTestPassed = $this->saveUnitTest($user, $unit, $score, $finishedAt);
            }

            // Hearts: a wrong answer in a lesson costs a heart; real practice gives one back.
            $heartsChange = 0;
            if ($recent && $kind === AttemptKind::Lesson) {
                $heartsChange = -($total - $correct);
            } elseif ($recent && $kind === AttemptKind::Review && $this->reviewEarnsHeart($user, $answers, $localDay)) {
                $heartsChange = 1;
            }
            Hearts::change($user, $heartsChange, $finishedAt);

            // Streak and the day's activity.
            // A review with no real due words does not count as a day of learning.
            $realWork = $earns && ($kind !== AttemptKind::Review || $total > 0);
            // Only results that reach the server on the same day count for the
            // streak. Results sent on a later day (made offline) still give
            // points, but no streak day.
            $sameDay = $localDay->toDateString() === Streak::today($user)->toDateString();
            $firstToday = $recent && $realWork && $sameDay && Streak::registerActivity($user, $localDay);
            $bonus = ($firstToday && $user->streak_days > 1) ? (int) Setting::get('points_streak_bonus') : 0;

            $attempt = LessonAttempt::create([
                'user_id' => $user->id,
                'client_id' => $data['client_id'],
                'kind' => $kind,
                'lesson_id' => $lesson?->id,
                'unit_id' => $unit?->id ?? $lesson?->unit_id,
                'correct' => $correct,
                'total' => $total,
                'score' => $score,
                'points' => $points + $bonus,
                'hearts_change' => $heartsChange,
                'finished_at' => $finishedAt,
            ]);

            if ($points > 0) {
                $reason = match ($kind) {
                    AttemptKind::Lesson => PointReason::Lesson,
                    AttemptKind::Review => PointReason::Review,
                    AttemptKind::UnitTest => PointReason::UnitTest,
                };
                $this->addPoints($user, $points, $reason, $attempt);
            }
            if ($bonus > 0) {
                $this->addPoints($user, $bonus, PointReason::StreakBonus, $attempt);
            }
            $points += $bonus;

            $day = DailyActivity::where('user_id', $user->id)->whereDate('date', $localDay->toDateString())->first()
                ?? new DailyActivity(['user_id' => $user->id, 'date' => $localDay->toDateString()]);
            $day->points += $points;
            $day->lessons_completed += $kind === AttemptKind::Lesson && $earns ? 1 : 0;
            $day->save();

            $user->save();

            return ['attempt' => $attempt, 'points' => $points, 'duplicate' => false, 'unit_test_passed' => $unitTestPassed, 'out_of_hearts' => $outOfHearts];
        });
    }

    /** Save where the learner stopped in a lesson, so they can resume later. */
    public function saveResume(User $user, int $lessonId, ?array $state): void
    {
        $progress = LessonProgress::firstOrNew(['user_id' => $user->id, 'lesson_id' => $lessonId]);
        $progress->status ??= LessonStatus::InProgress;
        $progress->resume_state = $state;
        $progress->save();
    }

    /**
     * The lesson or unit of a result. Content that was unpublished, deleted or
     * made Plus-only after the phone downloaded it is still accepted.
     *
     * @return array{0: ?Lesson, 1: ?Unit}
     */
    private function content(User $user, AttemptKind $kind, array $data, Carbon $at): array
    {
        if ($kind === AttemptKind::Review) {
            return [null, null];
        }

        if ($kind === AttemptKind::UnitTest) {
            $unit = Unit::withTrashed()->with('level')->find($data['unit_id'] ?? null);
            if (! $unit || ! $unit->level->first_published_at || ! $unit->couldBeOnPhone($user, $at)) {
                throw ValidationException::withMessages(['unit_id' => 'Unknown unit.']);
            }

            return [null, $unit];
        }

        $lesson = Lesson::withTrashed()->with(['unit' => fn ($q) => $q->withTrashed(), 'unit.level'])->find($data['lesson_id'] ?? null);
        if (! $lesson || ! $lesson->unit->level->first_published_at
            || ! $lesson->unit->couldBeOnPhone($user, $at) || ! $lesson->couldBeOnPhone($user, $at)) {
            throw ValidationException::withMessages(['lesson_id' => 'Unknown lesson.']);
        }

        return [$lesson, $lesson->unit];
    }

    private function points(User $user, AttemptKind $kind, ?Lesson $lesson, ?Unit $unit, Collection $answers, Carbon $localDay, Carbon $finishedAt): int
    {
        $perCorrect = (int) Setting::get('points_per_correct_answer');

        // Each word earns points once per attempt, so repeating a word adds nothing.
        $correctWords = $answers->where('correct', true)->map(fn ($a) => $a['item_id'] ?? 'q'.$a['_index'])->unique()->count();

        $points = match ($kind) {
            AttemptKind::Lesson => $this->lessonPoints($user, $lesson, min($correctWords, $this->questionCount($lesson)) * $perCorrect, $localDay),
            AttemptKind::Review => (int) floor($correctWords * $perCorrect * (int) Setting::get('review_points_percent') / 100),
            // A unit test earns points only once: the first time it is passed.
            // Failed tests earn nothing, so they cannot be repeated for points.
            AttemptKind::UnitTest => $this->unitTestPoints($user, $unit, $answers, $correctWords, $perCorrect),
        };

        // A double-points event counts when the lesson was done, like on the
        // phone, also when the result is sent later (made offline).
        return $points * PointBoost::currentMultiplier($finishedAt);
    }

    /**
     * Full points the first time. A retry earns retry_points_percent,
     * but only the first retry of that lesson each day.
     */
    private function lessonPoints(User $user, Lesson $lesson, int $answerPoints, Carbon $localDay): int
    {
        $points = $answerPoints + (int) Setting::get('points_per_lesson');

        $progress = LessonProgress::where('user_id', $user->id)->where('lesson_id', $lesson->id)
            ->where('status', LessonStatus::Completed)->first();
        if (! $progress) {
            return $points;
        }

        $attempts = LessonAttempt::where('user_id', $user->id)->where('lesson_id', $lesson->id)->where('kind', AttemptKind::Lesson);
        $firstId = (clone $attempts)->where('points', '>', 0)->min('id');

        $retriedToday = $attempts->where('points', '>', 0)
            ->when($firstId, fn ($q) => $q->whereKeyNot($firstId))
            ->whereBetween('finished_at', [$localDay->copy()->startOfDay()->setTimezone('UTC'), $localDay->copy()->endOfDay()->setTimezone('UTC')])
            ->exists();

        return $retriedToday ? 0 : (int) floor($points * (int) Setting::get('retry_points_percent') / 100);
    }

    private function unitTestPoints(User $user, Unit $unit, Collection $answers, int $correctWords, int $perCorrect): int
    {
        $alreadyPassed = UnitProgress::where('user_id', $user->id)->where('unit_id', $unit->id)
            ->whereNotNull('test_passed_at')->exists();
        if ($alreadyPassed || $this->score($answers) < $this->passMark($unit)) {
            return 0;
        }

        return min($correctWords, $this->unitQuestionCount($unit)) * $perCorrect;
    }

    private function score(Collection $answers): int
    {
        return (int) round($answers->where('correct', true)->count() / max(1, $answers->count()) * 100);
    }

    private function passMark(Unit $unit): int
    {
        return $unit->pass_mark ?? (int) Setting::get('unit_test_pass_mark');
    }

    /** How many questions a unit test has. */
    private function unitQuestionCount(Unit $unit): int
    {
        return max($unit->questions()->published()->count(), (int) Setting::get('lesson_question_count'));
    }

    private function questionCount(?Lesson $lesson): int
    {
        return (int) ($lesson?->question_count ?? Setting::get('lesson_question_count'));
    }

    /**
     * Only answers about real words of this lesson, unit or review set count.
     * Other answers, and answers over the limit, are left out: the admin may
     * have moved a word or made the lesson shorter since the phone downloaded it.
     */
    private function checkedAnswers(User $user, AttemptKind $kind, ?Lesson $lesson, ?Unit $unit, Collection $answers, Carbon $at): Collection
    {
        $answers = $answers->values()->map(fn ($a, $i) => [...$a, '_index' => $i]);
        $itemIds = $answers->pluck('item_id')->filter()->unique();

        if ($kind === AttemptKind::Review) {
            // Only words that were really due for this learner. Others are ignored.
            $due = ItemProgress::where('user_id', $user->id)->whereIn('item_id', $itemIds)
                ->where('due_at', '<=', $at)->pluck('item_id')->all();

            return $answers->filter(fn ($a) => in_array($a['item_id'] ?? null, $due))->values();
        }

        $lessonIds = $kind === AttemptKind::Lesson ? [$lesson->id] : $unit->lessons()->withTrashed()->pluck('id')->all();
        $allowed = Item::withTrashed()->whereIn('id', $itemIds)->whereIn('lesson_id', $lessonIds)->get()
            ->filter(fn (Item $item) => $item->couldBeOnPhone($user, $at))
            ->pluck('id')->all();

        $max = self::ANSWERS_PER_QUESTION * ($kind === AttemptKind::Lesson ? $this->questionCount($lesson) : $this->unitQuestionCount($unit));
        $known = $answers->filter(fn ($a) => empty($a['item_id']) || in_array($a['item_id'], $allowed))->take($max)->values();

        if ($known->isEmpty()) {
            throw ValidationException::withMessages(['answers' => 'No answer is about a word of this lesson.']);
        }

        return $known;
    }

    private function reviewEarnsHeart(User $user, Collection $answers, Carbon $localDay): bool
    {
        if ($answers->pluck('item_id')->unique()->count() < self::REVIEW_MIN_WORDS_FOR_HEART) {
            return false;
        }

        $heartsToday = LessonAttempt::where('user_id', $user->id)->where('kind', AttemptKind::Review)
            ->where('hearts_change', '>', 0)
            ->whereBetween('finished_at', [$localDay->copy()->startOfDay()->setTimezone('UTC'), $localDay->copy()->endOfDay()->setTimezone('UTC')])
            ->count();

        return $heartsToday < self::REVIEW_HEARTS_PER_DAY;
    }

    private function addPoints(User $user, int $amount, PointReason $reason, ?LessonAttempt $source = null): void
    {
        $user->points += $amount;
        $user->pointEvents()->create([
            'amount' => $amount,
            'reason' => $reason,
            'source_type' => $source ? LessonAttempt::class : null,
            'source_id' => $source?->id,
        ]);
    }

    private function saveLessonProgress(User $user, Lesson $lesson, int $score, Carbon $finishedAt): void
    {
        $progress = LessonProgress::firstOrNew(['user_id' => $user->id, 'lesson_id' => $lesson->id]);
        $progress->status = LessonStatus::Completed;
        $progress->best_score = max((int) $progress->best_score, $score);
        $progress->attempts = (int) $progress->attempts + 1;
        $progress->completed_at ??= $finishedAt;
        $progress->resume_state = null;
        $progress->save();
    }

    private function saveUnitTest(User $user, Unit $unit, int $score, Carbon $finishedAt): bool
    {
        $passed = $score >= $this->passMark($unit);

        $progress = UnitProgress::firstOrNew(['user_id' => $user->id, 'unit_id' => $unit->id]);
        $progress->best_test_score = max((int) $progress->best_test_score, $score);
        if ($passed) {
            $progress->test_passed_at ??= $finishedAt;
        }
        $progress->save();

        return $passed;
    }

    /** The time the app says the lesson ended, but never in the future. */
    private function finishedAt(string $value): Carbon
    {
        $time = Carbon::parse($value)->utc();

        return $time->gt(now()) ? now() : $time;
    }
}
