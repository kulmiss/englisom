<?php

namespace Tests\Feature\Api;

use App\Enums\ContentStatus;
use App\Models\Item;
use App\Models\Lesson;
use App\Models\Question;
use App\Models\Setting;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

/**
 * Bugs found in the deep bug hunt (2026-12-21). Each test is the bug,
 * which must not happen again.
 */
class BugHuntFixesTest extends TestCase
{
    use RefreshDatabase;

    private User $user;

    private Lesson $lesson;

    private Item $free;

    private Item $premium;

    protected function setUp(): void
    {
        parent::setUp();
        $this->travelTo(now('Africa/Mogadishu')->setTime(12, 0)->utc());
        $this->user = User::factory()->create();
        $this->lesson = Lesson::factory()->create(['question_count' => 10]);
        $this->free = Item::factory()->for($this->lesson)->create(['english' => 'free word']);
        $this->premium = Item::factory()->for($this->lesson)->create(['english' => 'PREMIUM WORD', 'is_premium' => true]);
        Question::factory()->create(['lesson_id' => $this->lesson->id, 'item_id' => $this->premium->id, 'prompt' => 'PREMIUM WORD?']);
        Question::factory()->create(['lesson_id' => null, 'unit_id' => $this->lesson->unit_id, 'item_id' => $this->premium->id, 'prompt' => 'PREMIUM WORD test']);
        Sanctum::actingAs($this->user);
    }

    private function plus(): void
    {
        $this->user->forceFill(['plus_expires_at' => now()->addMonth()])->save();
    }

    private function attempt(string $kind, array $answers, array $extra = []): array
    {
        return [
            'client_id' => (string) Str::uuid(),
            'kind' => $kind,
            'lesson_id' => $kind === 'lesson' ? $this->lesson->id : null,
            'unit_id' => $kind === 'unit_test' ? $this->lesson->unit_id : null,
            'finished_at' => now()->toIso8601String(),
            'answers' => $answers,
            ...$extra,
        ];
    }

    public function test_failed_unit_tests_earn_no_points(): void
    {
        // 50% correct: below the pass mark (80).
        $answers = [['item_id' => $this->free->id, 'correct' => true], ['item_id' => null, 'correct' => false]];
        $attempts = collect(range(1, 50))->map(fn () => $this->attempt('unit_test', $answers))->all();

        $this->postJson('/api/v1/sync', ['attempts' => $attempts])->assertOk();

        $this->assertSame(0, $this->user->fresh()->points);
    }

    public function test_a_passed_unit_test_earns_points_once(): void
    {
        $answers = [['item_id' => $this->free->id, 'correct' => true]];
        $this->postJson('/api/v1/sync', ['attempts' => [$this->attempt('unit_test', $answers), $this->attempt('unit_test', $answers)]])->assertOk();

        // Points for 1 correct word, once (the second pass gives nothing).
        $this->assertSame((int) Setting::get('points_per_correct_answer'), $this->user->fresh()->points);
    }

    public function test_premium_words_cannot_be_read_through_favorites(): void
    {
        $this->putJson("/api/v1/items/{$this->premium->id}/favorite", ['favorite' => true])->assertNotFound();
        DB::table('item_progress')->insert(['user_id' => $this->user->id, 'item_id' => $this->premium->id, 'is_favorite' => true, 'box' => 0]);

        $this->assertStringNotContainsString('PREMIUM WORD', $this->getJson('/api/v1/favorites')->assertOk()->getContent());
    }

    public function test_premium_words_are_not_in_the_review_of_free_learners(): void
    {
        DB::table('item_progress')->insert(['user_id' => $this->user->id, 'item_id' => $this->premium->id, 'box' => 1, 'due_at' => now()->subDay()]);

        $this->assertStringNotContainsString('PREMIUM WORD', $this->getJson('/api/v1/review')->assertOk()->getContent());
    }

    public function test_unit_pack_questions_about_premium_words_are_left_out_for_free_learners(): void
    {
        $free = $this->getJson("/api/v1/units/{$this->lesson->unit_id}/pack")->assertOk();
        $this->assertStringNotContainsString('PREMIUM WORD', $free->getContent());

        $this->plus();
        $this->assertStringContainsString('PREMIUM WORD test', $this->getJson("/api/v1/units/{$this->lesson->unit_id}/pack")->getContent());
    }

    public function test_free_learners_see_plus_lessons_without_their_words(): void
    {
        $plusLesson = Lesson::factory()->for($this->lesson->unit)->create(['is_premium' => true, 'title' => 'Plus lesson', 'sort_order' => 5]);
        Item::factory()->for($plusLesson)->create(['english' => 'PLUS LESSON WORD']);

        $pack = $this->getJson("/api/v1/units/{$this->lesson->unit_id}/pack")->assertOk();
        $lesson = collect($pack->json('lessons'))->firstWhere('id', $plusLesson->id);

        $this->assertTrue($lesson['is_premium']);
        $this->assertSame([], $lesson['items']);
        $this->assertStringNotContainsString('PLUS LESSON WORD', $pack->getContent());
    }

    public function test_trial_lesson_has_no_premium_words(): void
    {
        $this->assertStringNotContainsString('PREMIUM WORD', $this->getJson('/api/v1/trial-lesson')->assertOk()->getContent());
    }

    public function test_pack_version_changes_when_the_learner_gets_plus(): void
    {
        $free = $this->getJson('/api/v1/course')->json('levels.0.units.0.pack_version');
        $this->plus();
        $plus = $this->getJson('/api/v1/course')->json('levels.0.units.0.pack_version');

        $this->assertNotSame($free, $plus);
        $this->assertSame($plus, $this->getJson("/api/v1/units/{$this->lesson->unit_id}/pack")->json('pack_version'));
    }

    public function test_a_quit_lesson_costs_hearts_but_gives_nothing(): void
    {
        $answers = [['item_id' => $this->free->id, 'correct' => false], ['item_id' => $this->free->id, 'correct' => false]];
        $this->postJson('/api/v1/sync', ['attempts' => [$this->attempt('lesson', $answers, ['abandoned' => true])]])->assertOk();

        $user = $this->user->fresh();
        $this->assertSame(3, $user->hearts);
        $this->assertSame(0, $user->points);
        $this->assertSame(0, $user->streak_days);
        $this->assertSame(0, $user->lessonProgress()->where('status', 'completed')->count());
    }

    public function test_sync_checks_words_with_few_queries(): void
    {
        $answers = collect(range(1, 20))->map(fn () => ['item_id' => $this->free->id, 'correct' => true])->all();
        $attempts = collect(range(1, 50))->map(fn () => $this->attempt('lesson', $answers, ['finished_at' => now()->subDays(5)->toIso8601String()]))->all();

        DB::enableQueryLog();
        $this->postJson('/api/v1/sync', ['attempts' => $attempts])->assertOk();

        $this->assertLessThan(1500, count(DB::getQueryLog()));
    }

    public function test_unknown_words_and_big_resume_states_are_refused(): void
    {
        $this->postJson('/api/v1/sync', ['attempts' => [$this->attempt('lesson', [['item_id' => 999999, 'correct' => true]])]])->assertUnprocessable();
        $this->postJson('/api/v1/sync', ['resume' => [['lesson_id' => $this->lesson->id, 'state' => ['x' => str_repeat('A', 30000)]]]])->assertUnprocessable();
        $this->postJson('/api/v1/sync', ['resume' => [['lesson_id' => $this->lesson->id, 'state' => ['index' => 3]]]])->assertOk();
    }

    public function test_draft_units_and_levels_give_no_progress(): void
    {
        $this->lesson->unit->level->forceFill(['status' => ContentStatus::Draft, 'first_published_at' => null])->save();

        $this->postJson('/api/v1/sync', ['attempts' => [$this->attempt('lesson', [['item_id' => $this->free->id, 'correct' => true]])]])->assertUnprocessable();
        $this->patchJson('/api/v1/me', ['placement_level_id' => $this->lesson->unit->level_id])->assertUnprocessable();
    }

    public function test_results_sent_on_a_later_day_give_points_but_no_streak(): void
    {
        $answers = [['item_id' => $this->free->id, 'correct' => true]];
        $yesterday = now()->subDay()->toIso8601String();

        $this->postJson('/api/v1/sync', ['attempts' => [$this->attempt('lesson', $answers, ['finished_at' => $yesterday])]])->assertOk();

        $user = $this->user->fresh();
        $this->assertGreaterThan(0, $user->points);
        $this->assertSame(0, $user->streak_days);

        // Sent the same day it was done (even after being offline): counts.
        $this->postJson('/api/v1/sync', ['attempts' => [$this->attempt('lesson', $answers, ['finished_at' => now()->subHours(3)->toIso8601String()])]])->assertOk();
        $this->assertSame(1, $this->user->fresh()->streak_days);
    }

    public function test_avatar_can_be_a_number(): void
    {
        $this->patchJson('/api/v1/me', ['avatar' => 3])->assertOk()->assertJsonPath('user.avatar', '3');
    }

    public function test_time_zone_can_change_only_once_a_week(): void
    {
        $this->patchJson('/api/v1/me', ['timezone' => 'Europe/London'])->assertOk()->assertJsonPath('user.timezone', 'Europe/London');
        $this->patchJson('/api/v1/me', ['timezone' => 'Pacific/Kiritimati', 'daily_goal' => 50])->assertOk()
            ->assertJsonPath('user.timezone', 'Europe/London')
            ->assertJsonPath('user.daily_goal', 50);
    }

    public function test_signed_in_learners_are_limited_per_learner_not_per_ip(): void
    {
        $other = User::factory()->create()->fresh();
        Sanctum::actingAs($this->user->fresh());
        for ($i = 0; $i < 120; $i++) {
            $this->getJson('/api/v1/me')->assertOk();
        }
        $this->getJson('/api/v1/me')->assertTooManyRequests();

        Sanctum::actingAs($other);
        $this->getJson('/api/v1/me')->assertOk();
    }

    public function test_a_long_lesson_with_many_wrong_answers_is_accepted(): void
    {
        // The admin allows lessons of up to 50 questions; the phone sends up
        // to 2 answers per question.
        $this->lesson->update(['question_count' => 40]);
        $answers = [
            ...array_fill(0, 40, ['item_id' => $this->free->id, 'correct' => true]),
            ...array_fill(0, 30, ['item_id' => $this->free->id, 'correct' => false]),
        ];
        $this->user->forceFill(['plus_expires_at' => now()->addMonth()])->save();

        $this->postJson('/api/v1/sync', ['attempts' => [$this->attempt('lesson', $answers)]])
            ->assertOk()
            ->assertJsonPath('results.0.duplicate', false);
    }
}
