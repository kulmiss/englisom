<?php

namespace Tests\Feature\Api;

use App\Enums\ContentStatus;
use App\Models\Item;
use App\Models\Lesson;
use App\Models\PointBoost;
use App\Models\Question;
use App\Models\Setting;
use App\Models\Unit;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class CourseApiTest extends TestCase
{
    use RefreshDatabase;

    private Unit $unit;

    protected function setUp(): void
    {
        parent::setUp();
        $this->unit = Unit::factory()->create(['title' => 'Greetings']);
        $lesson = Lesson::factory()->for($this->unit)->create(['title' => 'Say hello']);
        Item::factory()->for($lesson)->create(['english' => 'Hello', 'somali' => 'Salaan']);
        Item::factory()->for($lesson)->create(['english' => 'Secret', 'status' => ContentStatus::Draft]);
        Item::factory()->for($lesson)->create(['english' => 'Premium word', 'is_premium' => true]);
        Question::factory()->for($lesson)->create();
        Question::factory()->create(['lesson_id' => null, 'unit_id' => $this->unit->id, 'prompt' => 'Unit test question']);
    }

    public function test_course_map_lists_published_content(): void
    {
        Unit::factory()->for($this->unit->level)->create(['title' => 'Hidden', 'status' => ContentStatus::Draft]);
        Sanctum::actingAs(User::factory()->create());

        $this->getJson('/api/v1/course')
            ->assertOk()
            ->assertJsonCount(1, 'levels.0.units')
            ->assertJsonPath('levels.0.units.0.title', 'Greetings')
            ->assertJsonPath('levels.0.units.0.lessons.0.word_count', 2);
    }

    public function test_unit_pack_has_words_questions_and_unit_test(): void
    {
        Sanctum::actingAs(User::factory()->create());

        $this->getJson("/api/v1/units/{$this->unit->id}/pack")
            ->assertOk()
            ->assertJsonPath('lessons.0.items.0.english', 'Hello')
            ->assertJsonCount(1, 'lessons.0.items') // no draft, no premium for free learners
            ->assertJsonCount(1, 'lessons.0.questions')
            ->assertJsonPath('unit_test.0.prompt', 'Unit test question')
            ->assertJsonPath('pass_mark', 80);
    }

    public function test_plus_learners_get_premium_words(): void
    {
        $user = User::factory()->create();
        $user->forceFill(['plus_expires_at' => now()->addMonth()])->save();
        Sanctum::actingAs($user);

        $this->getJson("/api/v1/units/{$this->unit->id}/pack")->assertJsonCount(2, 'lessons.0.items');
    }

    public function test_premium_units_need_plus(): void
    {
        $this->unit->update(['is_premium' => true]);
        Sanctum::actingAs(User::factory()->create());

        $this->getJson("/api/v1/units/{$this->unit->id}/pack")->assertForbidden();
    }

    public function test_pack_version_changes_when_a_word_changes(): void
    {
        Sanctum::actingAs(User::factory()->create());
        $before = $this->getJson("/api/v1/units/{$this->unit->id}/pack")->json('pack_version');

        $this->travel(1)->minute();
        Item::where('english', 'Hello')->first()->update(['somali' => 'Haye']);

        $after = $this->getJson("/api/v1/units/{$this->unit->id}/pack")->json('pack_version');
        $this->assertNotSame($before, $after);
    }

    public function test_pack_version_changes_when_a_default_in_settings_changes(): void
    {
        Sanctum::actingAs(User::factory()->create());
        $pack = fn () => $this->getJson("/api/v1/units/{$this->unit->id}/pack")->json();
        $before = $pack();

        Setting::set('unit_test_pass_mark', $before['pass_mark'] - 10);
        $after = $pack();
        $this->assertSame($before['pass_mark'] - 10, $after['pass_mark']);
        $this->assertNotSame($before['pack_version'], $after['pack_version']);

        Setting::set('lesson_question_count', 7);
        $this->assertNotSame($after['pack_version'], $pack()['pack_version']);
    }

    public function test_an_empty_lesson_is_not_sent_to_the_app(): void
    {
        Sanctum::actingAs(User::factory()->create());
        $empty = Lesson::factory()->for($this->unit)->create(['title' => 'Coming soon', 'sort_order' => 0]);
        Item::factory()->for($empty)->create(['status' => ContentStatus::Draft]);

        $course = collect($this->getJson('/api/v1/course')->json('levels.0.units.0.lessons'))->pluck('title');
        $pack = collect($this->getJson("/api/v1/units/{$this->unit->id}/pack")->json('lessons'))->pluck('title');

        $this->assertNotContains('Coming soon', $course);
        $this->assertNotContains('Coming soon', $pack);
        $this->assertContains('Say hello', $pack);
        $this->getJson('/api/v1/trial-lesson')->assertJsonPath('lesson.title', 'Say hello');
    }

    public function test_a_lesson_with_only_plus_words_shows_as_plus_for_free_learners(): void
    {
        $lesson = Lesson::factory()->for($this->unit)->create(['title' => 'Plus words', 'sort_order' => 5]);
        $word = Item::factory()->for($lesson)->create(['is_premium' => true]);
        Question::factory()->for($lesson)->create(['item_id' => $word->id]);

        $user = User::factory()->create();
        Sanctum::actingAs($user);
        $course = collect($this->getJson('/api/v1/course')->json('levels.0.units.0.lessons'))->keyBy('title');
        $pack = collect($this->getJson("/api/v1/units/{$this->unit->id}/pack")->json('lessons'))->keyBy('title');
        $this->assertTrue($course['Plus words']['is_premium']);
        $this->assertTrue($pack['Plus words']['is_premium']);
        $this->assertFalse($course['Say hello']['is_premium']);
        $this->assertFalse($pack['Say hello']['is_premium']);

        $user->forceFill(['plus_expires_at' => now()->addMonth()])->save();
        $course = collect($this->getJson('/api/v1/course')->json('levels.0.units.0.lessons'))->keyBy('title');
        $pack = collect($this->getJson("/api/v1/units/{$this->unit->id}/pack")->json('lessons'))->keyBy('title');
        $this->assertFalse($course['Plus words']['is_premium']);
        $this->assertFalse($pack['Plus words']['is_premium']);

        // The free trial lesson is never one with only Plus words.
        $this->lesson()->update(['sort_order' => 9]);
        $this->getJson('/api/v1/trial-lesson')->assertJsonPath('lesson.title', 'Say hello');
    }

    private function lesson(): Lesson
    {
        return Lesson::where('title', 'Say hello')->first();
    }

    public function test_a_unit_with_no_lesson_to_play_is_not_sent(): void
    {
        Sanctum::actingAs(User::factory()->create());
        $soon = Unit::factory()->for($this->unit->level)->create(['title' => 'Soon']);
        Lesson::factory()->for($soon)->create();

        $units = collect($this->getJson('/api/v1/course')->json('levels.0.units'))->pluck('title');
        $this->assertSame(['Greetings'], $units->all());
    }

    public function test_trial_lesson_works_without_sign_in(): void
    {
        $this->getJson('/api/v1/trial-lesson')
            ->assertOk()
            ->assertJsonPath('lesson.title', 'Say hello')
            ->assertJsonPath('lesson.items.0.english', 'Hello');
    }

    public function test_config_works_without_sign_in(): void
    {
        $this->getJson('/api/v1/config')
            ->assertOk()
            ->assertJsonPath('hearts_max', 5)
            ->assertJsonPath('points_multiplier', 1)
            ->assertJsonPath('features.shop', true)
            ->assertJsonPath('points_multiplier_ends_at', null);
    }

    public function test_config_says_when_double_points_end(): void
    {
        $this->freezeSecond();
        PointBoost::create(['title' => 'Ramadan', 'multiplier' => 2, 'starts_at' => now()->subHour(), 'ends_at' => now()->addHours(3)]);

        $this->getJson('/api/v1/config')
            ->assertJsonPath('points_multiplier', 2)
            ->assertJsonPath('points_multiplier_ends_at', now()->addHours(3)->toIso8601String());
    }
}
