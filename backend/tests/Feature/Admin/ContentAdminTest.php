<?php

namespace Tests\Feature\Admin;

use App\Enums\ContentStatus;
use App\Filament\Resources\Items\ItemResource;
use App\Filament\Resources\Items\Pages\ListItems;
use App\Filament\Resources\Lessons\LessonResource;
use App\Filament\Resources\Lessons\Pages\EditLesson;
use App\Filament\Resources\Lessons\RelationManagers\ItemsRelationManager;
use App\Filament\Resources\Levels\LevelResource;
use App\Filament\Resources\Levels\Pages\CreateLevel;
use App\Filament\Resources\Levels\Pages\EditLevel;
use App\Filament\Resources\Units\Pages\ListUnits;
use App\Filament\Resources\Units\UnitResource;
use App\Filament\Widgets\LearnersChart;
use App\Filament\Widgets\StatsOverview;
use App\Models\Item;
use App\Models\Lesson;
use App\Models\Level;
use App\Models\Unit;
use Filament\Actions\Testing\TestAction;
use Livewire\Livewire;

class ContentAdminTest extends AdminTestCase
{
    public function test_every_content_page_opens(): void
    {
        $item = Item::factory()->create();

        $this->get('/admin')->assertOk();
        $this->get(LevelResource::getUrl('index'))->assertOk();
        $this->get(LevelResource::getUrl('edit', ['record' => $item->lesson->unit->level]))->assertOk();
        $this->get(UnitResource::getUrl('index'))->assertOk();
        $this->get(UnitResource::getUrl('edit', ['record' => $item->lesson->unit]))->assertOk();
        $this->get(LessonResource::getUrl('index'))->assertOk();
        $this->get(LessonResource::getUrl('edit', ['record' => $item->lesson]))->assertOk();
        $this->get(ItemResource::getUrl('index'))->assertOk();
        $this->get(ItemResource::getUrl('edit', ['record' => $item]))->assertOk();
    }

    public function test_admin_can_create_a_level(): void
    {
        Livewire::test(CreateLevel::class)
            ->fillForm(['code' => 'A1', 'title' => 'Beginner', 'status' => 'draft'])
            ->call('create')
            ->assertHasNoFormErrors();

        $this->assertDatabaseHas('levels', ['code' => 'A1', 'status' => 'draft']);
    }

    public function test_admin_can_add_a_word_inside_a_lesson(): void
    {
        $lesson = Lesson::factory()->create();

        Livewire::test(ItemsRelationManager::class, ['ownerRecord' => $lesson, 'pageClass' => EditLesson::class])
            ->callAction(TestAction::make('create')->table(), data: ['type' => 'word', 'english' => 'Water', 'somali' => 'Biyo', 'status' => 'draft'])
            ->assertHasNoActionErrors();

        $this->assertDatabaseHas('items', ['lesson_id' => $lesson->id, 'english' => 'Water']);
    }

    public function test_admin_can_publish_many_words_at_once(): void
    {
        $items = Item::factory()->count(3)->create(['status' => ContentStatus::Draft]);

        Livewire::test(ListItems::class)->callTableBulkAction('publish', $items);

        $this->assertSame(3, Item::published()->count());
    }

    public function test_a_deleted_word_can_be_restored(): void
    {
        $item = Item::factory()->create();
        $item->delete();

        Livewire::test(ListItems::class)
            ->assertCanNotSeeTableRecords([$item])
            ->filterTable('trashed', true)
            ->assertCanSeeTableRecords([$item])
            ->callAction(TestAction::make('restore')->table($item));

        $this->assertFalse($item->fresh()->trashed());
    }

    public function test_a_level_with_units_cannot_be_deleted(): void
    {
        $unit = Unit::factory()->create();
        Livewire::test(EditLevel::class, ['record' => $unit->level->getRouteKey()])->assertActionHidden('delete');

        $empty = Level::factory()->create(['code' => 'C2']);
        Livewire::test(EditLevel::class, ['record' => $empty->getRouteKey()])->assertActionVisible('delete');
    }

    public function test_units_can_be_filtered_by_level(): void
    {
        $a1 = Unit::factory()->for(Level::factory()->create(['code' => 'A1']))->create();
        $a2 = Unit::factory()->for(Level::factory()->create(['code' => 'A2']))->create();

        Livewire::test(ListUnits::class)
            ->filterTable('level', $a1->level_id)
            ->assertCanSeeTableRecords([$a1])
            ->assertCanNotSeeTableRecords([$a2]);
    }

    public function test_lesson_phone_preview_shows_the_words(): void
    {
        $item = Item::factory()->create(['english' => 'Water', 'somali' => 'Biyo']);

        Livewire::test(EditLesson::class, ['record' => $item->lesson->getRouteKey()])
            ->assertActionVisible('preview');

        $html = view('filament.lesson-preview', ['lesson' => $item->lesson])->render();
        $this->assertStringContainsString('Water', $html);
        $this->assertStringContainsString('Biyo', $html);
    }

    public function test_changes_are_saved_in_the_activity_log(): void
    {
        $level = Level::factory()->create(['title' => 'Old']);
        $level->update(['title' => 'New']);

        $this->assertDatabaseHas('activity_log', ['subject_id' => $level->id, 'description' => 'updated', 'causer_id' => $this->admin->id]);
        $this->get('/admin/activities')->assertOk()->assertSee('Level');
    }

    public function test_dashboard_shows_key_numbers(): void
    {
        $this->get('/admin')->assertOk();

        Livewire::test(StatsOverview::class)->assertSee('Plus learners');
        Livewire::test(LearnersChart::class)->assertOk();
    }
}
