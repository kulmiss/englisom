<?php

namespace Tests\Feature\Admin;

use App\Enums\ContentStatus;
use App\Enums\ItemType;
use App\Filament\Imports\ItemImporter;
use App\Filament\Resources\Items\Pages\EditItem;
use App\Filament\Resources\Items\Pages\ListItems;
use App\Models\Item;
use App\Support\WebpImage;
use Filament\Actions\Imports\Models\Import;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Livewire\Livewire;

class ImportExportTest extends AdminTestCase
{
    private function importRows(array $rows): void
    {
        $import = new Import([
            'file_name' => 'words.csv', 'file_path' => 'words.csv', 'importer' => ItemImporter::class, 'total_rows' => count($rows),
        ]);
        $import->user()->associate($this->admin);
        $import->save();

        $columns = ['level', 'unit', 'lesson', 'type', 'english', 'somali', 'pronunciation_so', 'example_en', 'example_so'];
        $importer = new ItemImporter($import, array_combine($columns, $columns), []);

        foreach ($rows as $row) {
            $importer(array_combine($columns, $row));
        }
    }

    public function test_csv_rows_create_levels_units_lessons_and_words_as_drafts(): void
    {
        $this->importRows([
            ['A1', 'Food', 'Fruit', 'word', 'Apple', 'Tufaax', 'Ab-bal', 'Amina eats an apple.', 'Amina tufaax ayay cuntaa.'],
            ['A1', 'Food', 'Fruit', 'phrase', 'I am hungry', 'Waan gaajaysanahay', '', '', ''],
        ]);

        $apple = Item::where('english', 'Apple')->firstOrFail();
        $this->assertSame('Tufaax', $apple->somali);
        $this->assertSame(ContentStatus::Draft, $apple->status);
        $this->assertSame('Fruit', $apple->lesson->title);
        $this->assertSame('Food', $apple->lesson->unit->title);
        $this->assertSame('A1', $apple->lesson->unit->level->code);
        $this->assertSame(ItemType::Phrase, Item::where('english', 'I am hungry')->first()->type);
    }

    public function test_importing_the_same_word_again_updates_it(): void
    {
        $this->importRows([['A1', 'Food', 'Fruit', 'word', 'Apple', 'Tufaax', '', '', '']]);
        Item::first()->update(['status' => ContentStatus::Published]);

        $this->importRows([['A1', 'Food', 'Fruit', 'word', 'Apple', 'Tufaax cas', '', '', '']]);

        $this->assertSame(1, Item::count());
        $this->assertSame('Tufaax cas', Item::first()->somali);
        $this->assertSame(ContentStatus::Published, Item::first()->status);
    }

    public function test_import_and_export_buttons_are_on_the_words_page(): void
    {
        Livewire::test(ListItems::class)
            ->assertActionVisible('import')
            ->assertActionVisible('export');
    }

    public function test_uploaded_images_become_small_webp_files(): void
    {
        Storage::fake('public');
        $file = UploadedFile::fake()->image('camel.jpg', 2000, 1500);

        $path = WebpImage::store($file, 'images');

        Storage::disk('public')->assertExists($path);
        $this->assertStringEndsWith('.webp', $path);
        [$width, $height, $type] = getimagesizefromstring(Storage::disk('public')->get($path));
        $this->assertSame(IMAGETYPE_WEBP, $type);
        $this->assertSame(800, $width);
        $this->assertSame(600, $height);
    }

    public function test_word_audio_must_be_small(): void
    {
        Storage::fake('public');
        $item = Item::factory()->create();

        Livewire::test(EditItem::class, ['record' => $item->getRouteKey()])
            ->fillForm(['audio_path' => UploadedFile::fake()->create('hello.ogg', 3000, 'audio/ogg')])
            ->call('save')
            ->assertHasFormErrors(['audio_path']);

        Livewire::test(EditItem::class, ['record' => $item->getRouteKey()])
            ->fillForm(['audio_path' => UploadedFile::fake()->create('hello.ogg', 30, 'audio/ogg')])
            ->call('save')
            ->assertHasNoFormErrors();
    }
}
