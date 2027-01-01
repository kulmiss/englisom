<?php

namespace Tests\Feature\Api;

use App\Models\Badge;
use App\Models\Item;
use App\Models\Lesson;
use App\Models\PointBoost;
use App\Models\Question;
use App\Models\Setting;
use App\Models\ShopItem;
use App\Models\User;
use Database\Seeders\AppDataSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Collection;
use Illuminate\Support\Str;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ProgressApiTest extends TestCase
{
    use RefreshDatabase;

    private User $user;

    private Lesson $lesson;

    /** @var Collection<int, Item> */
    private $items;

    protected function setUp(): void
    {
        parent::setUp();
        $this->travelTo(now()->setTimezone('Africa/Mogadishu')->setTime(12, 0)->utc());
        $this->user = User::factory()->create();
        $this->lesson = Lesson::factory()->create();
        $this->items = Item::factory()->count(4)->for($this->lesson)->create();
        Sanctum::actingAs($this->user);
    }

    private function attempt(array $correct, array $extra = []): array
    {
        return [
            'client_id' => (string) Str::uuid(),
            'kind' => 'lesson',
            'lesson_id' => $this->lesson->id,
            'finished_at' => now()->toIso8601String(),
            'answers' => collect($correct)->map(fn ($ok, $i) => ['item_id' => $this->items[$i % 4]->id, 'correct' => $ok])->all(),
            ...$extra,
        ];
    }

    private function sync(array ...$attempts)
    {
        return $this->postJson('/api/v1/sync', ['attempts' => $attempts])->assertOk();
    }

    public function test_a_finished_lesson_earns_points_and_starts_a_streak(): void
    {
        // 3 right answers × 1 + 10 for the lesson
        $this->sync($this->attempt([true, true, true, false]))
            ->assertJsonPath('results.0.points', 13)
            ->assertJsonPath('user.points', 13)
            ->assertJsonPath('user.streak_days', 1)
            ->assertJsonPath('user.hearts', 4);

        $this->assertDatabaseHas('lesson_progress', ['user_id' => $this->user->id, 'lesson_id' => $this->lesson->id, 'status' => 'completed', 'best_score' => 75]);
        $this->assertDatabaseHas('daily_activity', ['user_id' => $this->user->id, 'points' => 13, 'lessons_completed' => 1]);
    }

    public function test_sending_the_same_result_twice_counts_once(): void
    {
        $attempt = $this->attempt([true, true]);
        $this->sync($attempt);
        $this->sync($attempt)->assertJsonPath('results.0.duplicate', true);

        $this->assertSame(12, $this->user->fresh()->points);
    }

    public function test_a_retried_lesson_earns_fewer_points(): void
    {
        $this->sync($this->attempt([true, true]));
        $this->sync($this->attempt([true, true]))->assertJsonPath('results.0.points', 6); // 50%
    }

    public function test_streak_goes_up_on_the_next_day_with_a_bonus(): void
    {
        $this->sync($this->attempt([true]));
        $this->travel(1)->day();

        $this->sync($this->attempt([true]))
            ->assertJsonPath('user.streak_days', 2)
            ->assertJsonPath('results.0.points', 5 + 5); // retry 50% of 11 = 5, plus streak bonus 5
    }

    public function test_a_missed_day_resets_the_streak_and_can_be_repaired(): void
    {
        $this->user->forceFill(['points' => 1000])->save();
        $this->sync($this->attempt([true]));
        $this->travel(1)->day();
        $this->sync($this->attempt([true]));
        $this->travel(2)->days(); // missed one day

        $this->getJson('/api/v1/me')->assertJsonPath('user.streak_days', 0)->assertJsonPath('user.can_repair_streak', true);

        $this->seed(AppDataSeeder::class);
        $this->postJson('/api/v1/shop/streak_repair/buy')->assertOk()->assertJsonPath('user.streak_days', 2);

        $this->sync($this->attempt([true]))->assertJsonPath('user.streak_days', 3);
    }

    public function test_a_streak_freeze_covers_a_missed_day(): void
    {
        $this->user->forceFill(['points' => 1000])->save();
        $this->seed(AppDataSeeder::class);
        $this->sync($this->attempt([true]));
        $this->postJson('/api/v1/shop/streak_freeze/buy')->assertOk()->assertJsonPath('user.streak_freezes', 1);

        $this->travel(2)->days();
        $this->getJson('/api/v1/me')->assertJsonPath('user.streak_days', 1);
        $this->sync($this->attempt([true]))->assertJsonPath('user.streak_days', 2)->assertJsonPath('user.streak_freezes', 0);
    }

    public function test_a_freeze_bought_after_a_missed_day_does_not_bring_the_streak_back(): void
    {
        $this->user->forceFill(['points' => 1000])->save();
        $this->seed(AppDataSeeder::class);
        $this->sync($this->attempt([true]));
        $this->travel(1)->day();
        $this->sync($this->attempt([true]));
        $this->travel(2)->days(); // missed one day, no freeze

        $this->postJson('/api/v1/shop/streak_freeze/buy')->assertOk()
            ->assertJsonPath('user.streak_freezes', 1)
            ->assertJsonPath('user.streak_days', 0);

        $this->sync($this->attempt([true]))->assertJsonPath('user.streak_days', 1);
    }

    public function test_buying_needs_enough_points(): void
    {
        $this->seed(AppDataSeeder::class);

        $this->postJson('/api/v1/shop/streak_freeze/buy')->assertStatus(422);
    }

    public function test_more_hearts_in_settings_fill_a_learner_who_never_lost_one(): void
    {
        Setting::set('hearts_max', 7);
        $this->user->refresh(); // as saved: 5 hearts, never changed

        $this->getJson('/api/v1/me')
            ->assertJsonPath('user.hearts', 7)
            ->assertJsonPath('user.hearts_max', 7);
    }

    public function test_hearts_come_back_with_time(): void
    {
        $this->sync($this->attempt([false, false, true]));
        $this->getJson('/api/v1/me')->assertJsonPath('user.hearts', 3);

        $this->travel(61)->minutes(); // 30 minutes per heart
        $this->getJson('/api/v1/me')->assertJsonPath('user.hearts', 5);
    }

    public function test_plus_learners_do_not_lose_hearts(): void
    {
        $this->user->forceFill(['plus_expires_at' => now()->addMonth()])->save();

        $this->sync($this->attempt([false, false]))->assertJsonPath('user.hearts', 5);
    }

    public function test_review_earns_fewer_points_and_gives_a_heart_back(): void
    {
        $this->sync($this->attempt([false, true, true, true]));
        $this->travel(1)->day(); // the words are due for review tomorrow

        $this->sync([...$this->attempt([true, true, true, true]), 'kind' => 'review', 'lesson_id' => null])
            ->assertJsonPath('results.0.points', 2 + 5) // 4 words × 1 × 50%, plus the day-2 streak bonus
            ->assertJsonPath('user.hearts', 5);
    }

    public function test_answers_schedule_words_for_review(): void
    {
        $this->sync($this->attempt([true, false, true, true]));

        $this->assertDatabaseHas('item_progress', ['item_id' => $this->items[0]->id, 'box' => 1]);
        $this->assertDatabaseHas('item_progress', ['item_id' => $this->items[1]->id, 'box' => 1, 'wrong_count' => 1]);

        $this->getJson('/api/v1/review')->assertJsonCount(0, 'items');
        $this->travel(2)->days();
        $this->getJson('/api/v1/review')->assertJsonCount(4, 'items');
    }

    public function test_unit_test_pass_mark(): void
    {
        Question::factory()->create(['lesson_id' => null, 'unit_id' => $this->lesson->unit_id]);
        $test = fn (array $answers) => [...$this->attempt($answers), 'kind' => 'unit_test', 'lesson_id' => null, 'unit_id' => $this->lesson->unit_id];

        $this->sync($test([true, false, true, false]))->assertJsonPath('results.0.unit_test_passed', false);
        $this->sync($test([true, true, true, true]))->assertJsonPath('results.0.unit_test_passed', true);

        $this->assertDatabaseHas('unit_progress', ['unit_id' => $this->lesson->unit_id, 'best_test_score' => 100]);
    }

    public function test_double_points_event(): void
    {
        PointBoost::create(['title' => 'Eid', 'multiplier' => 2, 'starts_at' => now()->subHour(), 'ends_at' => now()->addHour()]);

        $this->sync($this->attempt([true]))->assertJsonPath('results.0.points', 22);
    }

    public function test_premium_lessons_need_plus(): void
    {
        // Plus-only from the start (never free, so no free copy can be on a phone).
        $this->lesson->forceFill(['is_premium' => true, 'plus_since' => null])->saveQuietly();

        $this->postJson('/api/v1/sync', ['attempts' => [$this->attempt([true])]])->assertStatus(422);
    }

    public function test_old_offline_results_save_progress_but_earn_no_points(): void
    {
        $this->sync($this->attempt([true], ['finished_at' => now()->subDays(20)->toIso8601String()]))
            ->assertJsonPath('results.0.points', 0);

        $this->assertDatabaseHas('lesson_progress', ['lesson_id' => $this->lesson->id, 'status' => 'completed']);
    }

    public function test_resume_state_is_saved_and_cleared_after_finishing(): void
    {
        $this->postJson('/api/v1/sync', ['resume' => [['lesson_id' => $this->lesson->id, 'state' => ['step' => 3]]]])->assertOk();
        $this->getJson('/api/v1/progress')->assertJsonPath('lessons.0.resume_state.step', 3);

        $this->sync($this->attempt([true]));
        $this->getJson('/api/v1/progress')->assertJsonPath('lessons.0.resume_state', null);
    }

    public function test_badges_are_given(): void
    {
        Badge::create(['key' => 'first_lesson', 'title_so' => 'Casharka 1aad', 'rule' => 'lessons_completed', 'threshold' => 1]);

        $this->sync($this->attempt([true]))->assertJsonPath('new_badges.0.key', 'first_lesson');
        $this->sync($this->attempt([true]))->assertJsonCount(0, 'new_badges');
        $this->getJson('/api/v1/badges')->assertJsonPath('badges.0.key', 'first_lesson');
    }

    public function test_points_spent_in_the_shop_still_count_for_the_points_badge(): void
    {
        Badge::create(['key' => 'points_50', 'title_so' => '50 dhibcood', 'rule' => 'points', 'threshold' => 50, 'sort_order' => 9]);
        $this->user->forceFill(['points' => 15])->save();
        $item = ShopItem::create(['key' => 'streak_freeze', 'title_so' => 'Barafaha', 'price_points' => 30]);
        $this->user->purchases()->create(['shop_item_id' => $item->id, 'points_spent' => 30]);
        $this->user->pointEvents()->create(['amount' => -30, 'reason' => 'purchase']);
        // Deleting the shop item also deletes its purchases.
        $item->delete();

        // 15 points left + 30 spent + this lesson: more than 50 earned.
        $this->sync($this->attempt([true]))->assertJsonPath('new_badges.0.key', 'points_50');
    }

    public function test_a_lost_streak_does_not_earn_a_streak_badge(): void
    {
        Badge::create(['key' => 'streak_7', 'title_so' => '7 maalmood', 'rule' => 'streak_days', 'threshold' => 7, 'sort_order' => 9]);
        // A streak of 10 that ended a week ago.
        $this->user->forceFill(['streak_days' => 10, 'last_streak_date' => now()->subWeek()->toDateString()])->save();

        $this->postJson('/api/v1/sync', ['resume' => [['lesson_id' => $this->lesson->id, 'state' => ['index' => 1]]]])
            ->assertOk()
            ->assertJsonCount(0, 'new_badges');
    }

    public function test_weekly_summary(): void
    {
        $this->sync($this->attempt([true, true]));

        $this->getJson('/api/v1/stats/weekly')
            ->assertOk()
            ->assertJsonCount(7, 'days')
            ->assertJsonPath('total_points', 12)
            ->assertJsonPath('total_lessons', 1);
    }
}
