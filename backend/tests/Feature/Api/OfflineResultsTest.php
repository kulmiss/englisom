<?php

namespace Tests\Feature\Api;

use App\Enums\ContentStatus;
use App\Http\Controllers\Api\ItemController;
use App\Models\ErrorReport;
use App\Models\Item;
use App\Models\Lesson;
use App\Models\PointBoost;
use App\Models\Purchase;
use App\Models\Setting;
use App\Models\User;
use Database\Seeders\AppDataSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Illuminate\Support\Str;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

/**
 * Bugs from hunts 5 and 6 (2026-12-22 and 23): work done offline must not get
 * lost, and hearts, reports and purchases must be counted right.
 */
class OfflineResultsTest extends TestCase
{
    use RefreshDatabase;

    private User $user;

    private Lesson $lesson;

    protected function setUp(): void
    {
        parent::setUp();
        $this->travelTo(now('Africa/Mogadishu')->setTime(15, 0)->utc());
        $this->user = User::factory()->create();
        $this->lesson = Lesson::factory()->create(['question_count' => 10]);
        Item::factory()->count(5)->for($this->lesson)->create();
        Sanctum::actingAs($this->user);
    }

    /** @param array<int, bool> $answers */
    private function lesson(array $answers, ?Carbon $at = null, array $extra = []): array
    {
        $ids = Item::withTrashed()->where('lesson_id', $this->lesson->id)->pluck('id');

        return [
            'client_id' => (string) Str::uuid(),
            'kind' => 'lesson',
            'lesson_id' => $this->lesson->id,
            'finished_at' => ($at ?? now())->toIso8601String(),
            'answers' => collect($answers)->map(fn ($ok, $i) => ['item_id' => $ids[$i % $ids->count()], 'correct' => $ok])->all(),
            ...$extra,
        ];
    }

    private function sync(array ...$attempts)
    {
        return $this->postJson('/api/v1/sync', ['attempts' => $attempts]);
    }

    private function assertLessonSaved(): void
    {
        $this->assertDatabaseHas('lesson_progress', ['user_id' => $this->user->id, 'lesson_id' => $this->lesson->id, 'status' => 'completed']);
        $this->assertGreaterThan(0, $this->user->fresh()->points);
    }

    public function test_double_points_count_when_the_lesson_was_done(): void
    {
        PointBoost::create(['title' => 'Eid', 'multiplier' => 2, 'starts_at' => now()->subHours(5), 'ends_at' => now()->subHours(2)]);

        $normal = 2 * (int) Setting::get('points_per_correct_answer') + (int) Setting::get('points_per_lesson');

        // Done offline during the event, sent after it ended: still double.
        $this->sync($this->lesson([true, true], now()->subHours(3)))->assertJsonPath('results.0.points', 2 * $normal);
    }

    public function test_a_result_counts_after_the_lesson_was_unpublished(): void
    {
        $this->lesson->update(['status' => ContentStatus::Draft]);

        $this->sync($this->lesson([true, true]))->assertOk();
        $this->assertLessonSaved();
    }

    public function test_a_result_counts_after_a_word_was_deleted_moved_or_unpublished(): void
    {
        $attempt = $this->lesson([true, true, true, true, true]);
        $items = Item::all();
        $items[0]->delete();
        $items[1]->update(['status' => ContentStatus::Draft]);
        $items[2]->update(['lesson_id' => Lesson::factory()->create()->id]);

        $this->sync($attempt)->assertOk();
        $this->assertLessonSaved();
        $this->assertDatabaseHas('lesson_attempts', ['total' => 4]); // the moved word is left out
    }

    public function test_a_result_counts_after_the_unit_was_deleted(): void
    {
        $this->lesson->unit->delete();

        $this->sync($this->lesson([true, true]))->assertOk();
        $this->assertLessonSaved();
    }

    public function test_a_result_counts_after_the_lesson_became_plus_only(): void
    {
        $this->lesson->update(['is_premium' => true]);

        $this->sync($this->lesson([true, true]))->assertOk();
        $this->assertLessonSaved();

        // Later, free learners cannot use it any more.
        $this->travel(20)->days();
        $this->sync($this->lesson([true, true]))->assertUnprocessable();
    }

    public function test_a_plus_lesson_counts_when_plus_ended_while_offline(): void
    {
        $this->lesson->forceFill(['is_premium' => true, 'plus_since' => null])->saveQuietly();
        $this->user->forceFill(['plus_expires_at' => now()->subHour()])->save();

        $this->sync($this->lesson([true, true], now()->subHours(2)))->assertOk();
        $this->assertLessonSaved();
        $this->sync($this->lesson([true, true], now()))->assertUnprocessable();
    }

    public function test_deleting_content_keeps_the_progress(): void
    {
        $this->sync($this->lesson([true, true]))->assertOk();
        $this->lesson->delete();

        $this->assertDatabaseCount('lesson_progress', 1);
        $this->assertDatabaseCount('item_progress', 2);
        $this->assertStringNotContainsString("\"id\":{$this->lesson->id},\"title\"", $this->getJson("/api/v1/units/{$this->lesson->unit_id}/pack")->assertOk()->getContent());
    }

    public function test_a_lesson_at_zero_hearts_is_saved_but_earns_nothing(): void
    {
        $this->user->forceFill(['hearts' => 0, 'hearts_updated_at' => now()])->save();

        $this->sync($this->lesson([true, true]))->assertOk()
            ->assertJsonPath('results.0.out_of_hearts', true)
            ->assertJsonPath('results.0.points', 0)
            ->assertJsonPath('user.streak_days', 0);
        $this->assertDatabaseHas('lesson_progress', ['lesson_id' => $this->lesson->id, 'status' => 'completed']);
    }

    public function test_honest_offline_lessons_with_a_heart_that_came_back_count(): void
    {
        // Offline: lost all 5 hearts by 13:00, waited for one heart (30 min), did a lesson at 13:35.
        $start = now()->subHours(2);
        $quit = $this->lesson([false, false, false, false, false], $start, ['abandoned' => true]);
        $later = $this->lesson([true, true], $start->copy()->addMinutes(35));

        // Even when the phone sends them in the wrong order.
        $this->sync($later, $quit)->assertOk();
        $this->assertLessonSaved();
        $this->assertSame(3, $this->getJson('/api/v1/me')->json('user.hearts') - 1); // 4 hearts came back in 2 hours
    }

    public function test_lessons_right_after_the_last_heart_do_not_count_offline(): void
    {
        $start = now()->subHours(2);

        $this->sync(
            $this->lesson([false, false, false, false, false], $start, ['abandoned' => true]),
            $this->lesson([true, true], $start->copy()->addMinutes(10)),
        )->assertJsonPath('results.1.out_of_hearts', true);
        $this->assertSame(0, $this->user->fresh()->points);
    }

    public function test_a_review_done_offline_counts_with_the_lesson_before_it(): void
    {
        $lesson = $this->lesson([true, true, true], now()->subHours(40));
        $review = [...$this->lesson([true, true, true]), 'kind' => 'review', 'lesson_id' => null];

        $this->sync($lesson, $review)->assertOk();

        $this->assertDatabaseHas('lesson_attempts', ['kind' => 'review', 'total' => 3]);
    }

    public function test_word_reports_are_limited_and_not_repeated(): void
    {
        $item = Item::first();
        $this->postJson("/api/v1/items/{$item->id}/report")->assertCreated();
        $this->postJson("/api/v1/items/{$item->id}/report", ['message' => 'Spelling'])->assertCreated();
        $this->assertSame(['Spelling'], ErrorReport::pluck('message')->all());

        foreach (Item::factory()->count(30)->for($this->lesson)->create() as $other) {
            $this->postJson("/api/v1/items/{$other->id}/report")->assertCreated();
        }
        $this->assertSame(ItemController::MAX_REPORTS_PER_DAY, ErrorReport::count());

        $draft = Item::factory()->create(['status' => ContentStatus::Draft]);
        $this->postJson("/api/v1/items/{$draft->id}/report")->assertNotFound();
    }

    public function test_a_repeated_purchase_buys_once(): void
    {
        $this->seed(AppDataSeeder::class);
        $this->user->forceFill(['points' => 1000])->save();
        $body = ['purchase_id' => (string) Str::uuid()];

        $this->postJson('/api/v1/shop/streak_freeze/buy', $body)->assertOk()->assertJsonPath('user.points', 800);
        $this->postJson('/api/v1/shop/streak_freeze/buy', $body)->assertOk()->assertJsonPath('user.points', 800);
        $this->assertSame(1, Purchase::count());
    }

    public function test_only_answers_of_the_api_have_the_mark(): void
    {
        $this->getJson('/api/v1/units/999/pack')->assertNotFound()->assertHeader('X-EngliSom-Api');
        $this->sync(['client_id' => 'bad'])->assertUnprocessable()->assertHeader('X-EngliSom-Api');
        $this->getJson('/api/wrong/sync')->assertNotFound()->assertHeaderMissing('X-EngliSom-Api');
    }

    public function test_many_people_behind_one_ip_can_sign_in(): void
    {
        for ($i = 0; $i < 100; $i++) {
            $this->postJson('/api/v1/auth/google', ['id_token' => "token-{$i}", 'device_name' => 'x'])->assertUnauthorized();
        }
        for ($i = 0; $i < 10; $i++) {
            $this->postJson('/api/v1/auth/google', ['id_token' => 'same', 'device_name' => 'x'])->assertUnauthorized();
        }
        $this->postJson('/api/v1/auth/google', ['id_token' => 'same', 'device_name' => 'x'])->assertTooManyRequests();
    }

    public function test_signing_out_stops_pushes_to_this_phone(): void
    {
        $this->user->devices()->create(['fcm_token' => 'mine']);
        $this->user->devices()->create(['fcm_token' => 'tablet']);
        $token = $this->user->createToken('phone')->plainTextToken;
        $this->app['auth']->forgetGuards();

        $this->postJson('/api/v1/auth/logout', ['fcm_token' => 'mine'], ['Authorization' => "Bearer {$token}"])->assertOk();

        $this->assertSame(['tablet'], $this->user->devices()->pluck('fcm_token')->all());
    }
}
