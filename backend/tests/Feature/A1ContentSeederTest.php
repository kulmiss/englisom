<?php

namespace Tests\Feature;

use App\Enums\ContentStatus;
use App\Models\Item;
use App\Models\Question;
use App\Models\Unit;
use Database\Seeders\A1ContentSeeder;
use Database\Seeders\SampleContentSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class A1ContentSeederTest extends TestCase
{
    use RefreshDatabase;

    public function test_it_loads_all_a1_content_as_draft(): void
    {
        $this->seed(A1ContentSeeder::class);

        $this->assertDatabaseCount('levels', 1);
        $this->assertDatabaseCount('units', 11);
        $this->assertDatabaseCount('lessons', 33);
        $this->assertDatabaseCount('items', 331);
        $this->assertDatabaseCount('questions', 55);
        $this->assertSame(0, Item::where('status', '!=', ContentStatus::Draft)->count());

        $greetings = Unit::where('title', 'Greetings')->first();
        $this->assertSame('Salaanta', $greetings->title_so);
        $this->assertNotEmpty($greetings->grammar_tip_so);

        $matching = Question::where('type', 'matching')->first();
        $this->assertCount(4, $matching->options);
    }

    public function test_it_runs_twice_and_merges_with_the_sample_without_duplicates(): void
    {
        $this->seed(SampleContentSeeder::class);
        $this->seed(A1ContentSeeder::class);
        $this->seed(A1ContentSeeder::class);

        $this->assertDatabaseCount('units', 11);
        $this->assertDatabaseCount('items', 331);
        $this->assertDatabaseCount('questions', 55);
    }
}
