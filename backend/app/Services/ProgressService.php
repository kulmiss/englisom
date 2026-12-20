<?php

namespace App\Services;

use App\Enums\AttemptKind;
use App\Enums\LessonStatus;
use App\Enums\PointReason;
use App\Models\DailyActivity;
use App\Models\Lesson;
use App\Models\LessonAttempt;
use App\Models\LessonProgress;
use App\Models\PointBoost;
use App\Models\Setting;
use App\Models\Unit;
use App\Models\UnitProgress;
use App\Models\User;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

/**
 * Saves a finished lesson, review or unit test from the app.
 * The server decides the points, so the app cannot cheat.
 */
class ProgressService
{
    /** Results older than this are kept but earn no points. */
    public const MAX_OFFLINE_DAYS = 14;

    /**
     * @param  array{client_id: string, kind: string, lesson_id?: ?int, unit_id?: ?int, answers: array<int, array{item_id?: ?int, correct: bool}>, finished_at: string}  $data
     * @return array{attempt: LessonAttempt, points: int, duplicate: bool, unit_test_passed: ?bool}
     */
    public function record(User $user, array $data): array
    {
        return DB::transaction(function () use ($user, $data) {
            $user = User::lockForUpdate()->findOrFail($user->id);

            $existing = LessonAttempt::where('user_id', $user->id)->where('client_id', $data['client_id'])->first();
            if ($existing) {
                return ['attempt' => $existing, 'points' => $existing->points, 'duplicate' => true, 'unit_test_passed' => null];
            }

            $kind = AttemptKind::from($data['kind']);
            [$lesson, $unit] = $this->content($user, $kind, $data);

            $answers = collect($data['answers']);
            $total = $answers->count();
            $correct = $answers->where('correct', true)->count();
            $score = (int) round($correct / max(1, $total) * 100);
            $finishedAt = $this->finishedAt($data['finished_at']);
            $countsForPoints = $finishedAt->gt(now()->subDays(self::MAX_OFFLINE_DAYS));

            // Words: spaced repetition.
            foreach ($answers as $answer) {
                if (! empty($answer['item_id'])) {
                    SpacedRepetition::answer($user, (int) $answer['item_id'], (bool) $answer['correct']);
                }
            }

            // Points.
            $points = $countsForPoints ? $this->points($user, $kind, $lesson, $correct) : 0;

            // Lesson and unit progress.
            $unitTestPassed = null;
            if ($kind === AttemptKind::Lesson) {
                $this->saveLessonProgress($user, $lesson, $score, $finishedAt);
            }
            if ($kind === AttemptKind::UnitTest) {
                $unitTestPassed = $this->saveUnitTest($user, $unit, $score, $finishedAt);
            }

            // Hearts: a wrong answer in a lesson costs a heart; practice gives one back.
            if ($kind === AttemptKind::Lesson) {
                Hearts::change($user, -($total - $correct));
            } elseif ($kind === AttemptKind::Review) {
                Hearts::change($user, 1);
            }

            // Streak and the day's activity.
            $localDay = $finishedAt->copy()->setTimezone($user->timezone ?: config('app.timezone'));
            $firstToday = Streak::registerActivity($user, $localDay);
            $bonus = ($firstToday && $user->streak_days > 1 && $countsForPoints) ? (int) Setting::get('points_streak_bonus') : 0;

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
            $day->lessons_completed += $kind === AttemptKind::Lesson ? 1 : 0;
            $day->save();

            $user->save();

            return ['attempt' => $attempt, 'points' => $points, 'duplicate' => false, 'unit_test_passed' => $unitTestPassed];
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

    /** @return array{0: ?Lesson, 1: ?Unit} */
    private function content(User $user, AttemptKind $kind, array $data): array
    {
        if ($kind === AttemptKind::Review) {
            return [null, null];
        }

        if ($kind === AttemptKind::UnitTest) {
            $unit = Unit::published()->find($data['unit_id'] ?? null);
            if (! $unit || ($unit->is_premium && ! $user->hasPlus())) {
                throw ValidationException::withMessages(['unit_id' => 'Unknown unit.']);
            }

            return [null, $unit];
        }

        $lesson = Lesson::published()->with('unit')->find($data['lesson_id'] ?? null);
        if (! $lesson || (($lesson->is_premium || $lesson->unit->is_premium) && ! $user->hasPlus())) {
            throw ValidationException::withMessages(['lesson_id' => 'Unknown lesson.']);
        }

        return [$lesson, $lesson->unit];
    }

    private function points(User $user, AttemptKind $kind, ?Lesson $lesson, int $correct): int
    {
        $points = $correct * (int) Setting::get('points_per_correct_answer');

        if ($kind === AttemptKind::Lesson) {
            $points += (int) Setting::get('points_per_lesson');

            $doneBefore = LessonProgress::where('user_id', $user->id)->where('lesson_id', $lesson->id)
                ->where('status', LessonStatus::Completed)->exists();
            if ($doneBefore) {
                $points = (int) floor($points * (int) Setting::get('retry_points_percent') / 100);
            }
        }

        if ($kind === AttemptKind::Review) {
            $points = (int) floor($points * (int) Setting::get('review_points_percent') / 100);
        }

        return $points * PointBoost::currentMultiplier();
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
        $passMark = $unit->pass_mark ?? (int) Setting::get('unit_test_pass_mark');
        $passed = $score >= $passMark;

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
