<?php

namespace Tests\Feature;

use App\Enums\ContentStatus;
use App\Models\Item;
use App\Models\Lesson;
use App\Models\Level;
use App\Models\Unit;
use Database\Seeders\SampleContentSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ContentModelsTest extends TestCase
{
    use RefreshDatabase;

    public function test_content_is_nested_level_unit_lesson_item(): void
    {
        $item = Item::factory()->create();

        $this->assertInstanceOf(Lesson::class, $item->lesson);
        $this->assertInstanceOf(Unit::class, $item->lesson->unit);
        $this->assertInstanceOf(Level::class, $item->lesson->unit->level);
    }

    public function test_published_scope_hides_drafts(): void
    {
        $lesson = Lesson::factory()->create();
        Item::factory()->for($lesson)->create(['status' => ContentStatus::Draft]);
        Item::factory()->for($lesson)->create(['status' => ContentStatus::Published]);

        $this->assertSame(1, $lesson->items()->published()->count());
    }

    public function test_deleting_a_unit_deletes_its_lessons_and_items(): void
    {
        $item = Item::factory()->create();
        $old = Item::factory()->for($item->lesson)->create();
        $old->delete();
        $this->travel(1)->minutes();
        $unit = $item->lesson->unit;
        $unit->delete();

        $this->assertSame(0, Lesson::count());
        $this->assertSame(0, Item::count());

        // They are only hidden: restoring brings back what was deleted together.
        $unit->restore();
        $this->assertSame(1, Lesson::count());
        $this->assertSame([$item->id], Item::pluck('id')->all());
    }

    public function test_sample_seeder_runs_twice_without_duplicates(): void
    {
        $this->seed(SampleContentSeeder::class);
        $this->seed(SampleContentSeeder::class);

        $this->assertDatabaseCount('levels', 1);
        $this->assertDatabaseCount('items', 6);
    }
}
