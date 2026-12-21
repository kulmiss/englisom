<?php

namespace Tests\Feature;

use App\Enums\PointReason;
use App\Models\Item;
use App\Models\Lesson;
use App\Models\User;
use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Tests\TestCase;

class LearnerModelsTest extends TestCase
{
    use RefreshDatabase;

    public function test_a_google_user_needs_no_password(): void
    {
        $user = User::create(['name' => 'Amina', 'email' => 'amina@example.com', 'google_id' => 'g-123']);

        $this->assertNull($user->fresh()->password);
        $this->assertSame(5, $user->fresh()->hearts);
    }

    public function test_plus_is_active_only_before_expiry(): void
    {
        $user = User::factory()->create();
        $this->assertFalse($user->hasPlus());

        $user->forceFill(['plus_expires_at' => now()->addMonth()])->save();
        $this->assertTrue($user->hasPlus());

        $user->forceFill(['plus_expires_at' => now()->subDay()])->save();
        $this->assertFalse($user->hasPlus());
    }

    public function test_progress_is_kept_when_content_is_edited(): void
    {
        $user = User::factory()->create();
        $lesson = Lesson::factory()->create();
        $item = Item::factory()->for($lesson)->create();
        $user->lessonProgress()->create(['lesson_id' => $lesson->id, 'best_score' => 90]);
        $user->itemProgress()->create(['item_id' => $item->id, 'box' => 2]);

        $lesson->update(['title' => 'New title']);
        $item->update(['somali' => 'Erey cusub']);

        $this->assertSame(90, $user->lessonProgress()->first()->best_score);
        $this->assertSame(2, $user->itemProgress()->first()->box);
    }

    public function test_one_progress_row_per_user_and_lesson(): void
    {
        $user = User::factory()->create();
        $lesson = Lesson::factory()->create();
        $user->lessonProgress()->create(['lesson_id' => $lesson->id]);

        $this->expectException(QueryException::class);
        DB::table('lesson_progress')->insert(['user_id' => $user->id, 'lesson_id' => $lesson->id]);
    }

    public function test_point_events_are_recorded(): void
    {
        $user = User::factory()->create();
        $user->pointEvents()->create(['amount' => 10, 'reason' => PointReason::Lesson]);

        $this->assertSame(PointReason::Lesson, $user->pointEvents()->first()->reason);
    }
}
