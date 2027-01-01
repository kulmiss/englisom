<?php

namespace Tests\Feature\Api;

use App\Models\Item;
use App\Models\Lesson;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Str;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

/**
 * The app can be changed by a cheater, so /sync must not trust it.
 * Each test is an attack that must fail.
 */
class SyncCheatingTest extends TestCase
{
    use RefreshDatabase;

    private User $user;

    private Lesson $lesson;

    protected function setUp(): void
    {
        parent::setUp();
        $this->travelTo(now()->setTimezone('Africa/Mogadishu')->setTime(12, 0)->utc());
        $this->user = User::factory()->create();
        $this->lesson = Lesson::factory()->create(['question_count' => 10]);
        Item::factory()->count(5)->for($this->lesson)->create();
        Sanctum::actingAs($this->user);
    }

    private function attempt(string $kind, array $answers, array $extra = []): array
    {
        return [
            'client_id' => (string) Str::uuid(),
            'kind' => $kind,
            'lesson_id' => $kind === 'lesson' ? $this->lesson->id : null,
            'finished_at' => now()->toIso8601String(),
            'answers' => $answers,
            ...$extra,
        ];
    }

    private function points(): int
    {
        return $this->user->fresh()->points;
    }

    public function test_fake_reviews_earn_nothing(): void
    {
        // 60 "correct" answers about words the learner never studied.
        $answers = Item::pluck('id')->map(fn ($id) => ['item_id' => $id, 'correct' => true])->pad(60, ['item_id' => null, 'correct' => true])->all();

        for ($i = 0; $i < 5; $i++) {
            $this->postJson('/api/v1/sync', ['attempts' => [$this->attempt('review', $answers)]])->assertOk();
        }

        $this->assertSame(0, $this->points());
        $this->assertSame(0, $this->user->fresh()->streak_days);
    }

    public function test_a_review_cannot_be_replayed_for_points(): void
    {
        $words = Item::pluck('id');
        $this->postJson('/api/v1/sync', ['attempts' => [$this->attempt('lesson', $words->map(fn ($id) => ['item_id' => $id, 'correct' => true])->all())]]);
        $this->travel(1)->day();
        $review = $words->map(fn ($id) => ['item_id' => $id, 'correct' => true])->all();

        $this->postJson('/api/v1/sync', ['attempts' => [$this->attempt('review', $review)]]);
        $after = $this->points();
        $this->postJson('/api/v1/sync', ['attempts' => [$this->attempt('review', $review), $this->attempt('review', $review)]]);

        $this->assertSame($after, $this->points()); // the words are no longer due
    }

    public function test_a_lesson_cannot_have_more_answers_than_questions_allow(): void
    {
        $answers = array_fill(0, 60, ['item_id' => null, 'correct' => true]);

        $this->postJson('/api/v1/sync', ['attempts' => [$this->attempt('lesson', $answers)]])->assertOk();

        // Answers over the limit are left out, and points stop at 10 questions + 10 for the lesson.
        $this->assertDatabaseHas('lesson_attempts', ['total' => 20]);
        $this->assertSame(20, $this->points());
    }

    public function test_answers_must_be_about_words_of_the_lesson(): void
    {
        $other = Item::factory()->create();

        $this->postJson('/api/v1/sync', ['attempts' => [$this->attempt('lesson', [['item_id' => $other->id, 'correct' => true]])]])
            ->assertStatus(422);
    }

    public function test_repeating_a_lesson_all_day_earns_points_only_once_more(): void
    {
        $answers = Item::pluck('id')->map(fn ($id) => ['item_id' => $id, 'correct' => true])->all();

        $this->postJson('/api/v1/sync', ['attempts' => [$this->attempt('lesson', $answers)]]); // 5 + 10 = 15
        $this->postJson('/api/v1/sync', ['attempts' => [$this->attempt('lesson', $answers)]]); // retry 50% = 7
        for ($i = 0; $i < 10; $i++) {
            $this->postJson('/api/v1/sync', ['attempts' => [$this->attempt('lesson', $answers)]]);
        }

        $this->assertSame(22, $this->points());
    }

    public function test_the_same_word_answered_many_times_counts_once(): void
    {
        $answers = array_fill(0, 20, ['item_id' => Item::first()->id, 'correct' => true]);

        $this->postJson('/api/v1/sync', ['attempts' => [$this->attempt('lesson', $answers)]])->assertOk();

        $this->assertSame(1 + 10, $this->points());
    }

    public function test_back_dated_results_do_not_make_a_streak(): void
    {
        $answers = Item::pluck('id')->map(fn ($id) => ['item_id' => $id, 'correct' => true])->all();
        $attempts = collect(range(14, 1))->map(fn ($days) => $this->attempt('lesson', $answers, [
            'finished_at' => now()->subDays($days)->toIso8601String(),
        ]))->all();

        $this->postJson('/api/v1/sync', ['attempts' => $attempts])->assertOk();

        // Only yesterday is recent enough to count (an offline lesson synced the next day).
        $this->assertLessThanOrEqual(2, $this->user->fresh()->streak_days);
        $this->assertLessThanOrEqual(15 + 7, $this->points());
    }

    public function test_fake_practice_does_not_refill_hearts(): void
    {
        $this->user->forceFill(['hearts' => 0, 'hearts_updated_at' => now()])->save();
        $answers = Item::pluck('id')->map(fn ($id) => ['item_id' => $id, 'correct' => true])->all();

        for ($i = 0; $i < 5; $i++) {
            $this->postJson('/api/v1/sync', ['attempts' => [$this->attempt('review', $answers)]]);
        }

        $this->assertSame(0, $this->user->fresh()->hearts);
    }

    public function test_real_practice_refills_at_most_five_hearts_a_day(): void
    {
        $items = Item::factory()->count(30)->for($this->lesson)->create();
        foreach ($items as $item) {
            $this->user->itemProgress()->create(['item_id' => $item->id, 'box' => 1, 'due_at' => now()->subHour()]);
        }
        $this->user->forceFill(['hearts' => 0, 'hearts_updated_at' => now()])->save();

        // 10 real reviews of 3 due words each.
        foreach ($items->chunk(3) as $chunk) {
            $answers = $chunk->map(fn ($i) => ['item_id' => $i->id, 'correct' => true])->values()->all();
            $this->postJson('/api/v1/sync', ['attempts' => [$this->attempt('review', $answers)]])->assertOk();
        }

        $this->assertSame(5, $this->user->fresh()->hearts);
    }
}
