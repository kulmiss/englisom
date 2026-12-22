<?php

namespace App\Filament\Imports;

use App\Enums\ContentStatus;
use App\Enums\ItemType;
use App\Models\Item;
use App\Models\Level;
use Filament\Actions\Imports\ImportColumn;
use Filament\Actions\Imports\Importer;
use Filament\Actions\Imports\Models\Import;
use Illuminate\Support\Number;

/**
 * Import words from a CSV file (for example the CSV files Claude drafts).
 *
 * Columns: level, unit, lesson, type, english, somali, pronunciation_so, example_en, example_so
 * Missing levels, units and lessons are created as drafts.
 * A word that already exists in the same lesson is updated, not copied.
 */
class ItemImporter extends Importer
{
    protected static ?string $model = Item::class;

    public static function getColumns(): array
    {
        $skip = fn () => null; // these columns only find the lesson

        return [
            ImportColumn::make('level')->label('Level code')->requiredMapping()->rules(['required', 'max:10'])->example('A1')->fillRecordUsing($skip),
            ImportColumn::make('unit')->label('Unit title')->requiredMapping()->rules(['required', 'max:255'])->example('Greetings')->fillRecordUsing($skip),
            ImportColumn::make('lesson')->label('Lesson title')->requiredMapping()->rules(['required', 'max:255'])->example('Say hello')->fillRecordUsing($skip),
            ImportColumn::make('type')->rules(['nullable', 'in:word,phrase'])->example('word')
                ->fillRecordUsing(fn (Item $record, ?string $state) => $record->type = $state ?: ItemType::Word),
            ImportColumn::make('english')->requiredMapping()->rules(['required', 'max:255'])->example('Hello'),
            ImportColumn::make('somali')->requiredMapping()->rules(['required', 'max:255'])->example('Salaan'),
            ImportColumn::make('pronunciation_so')->rules(['nullable', 'max:255'])->example('He-loo'),
            ImportColumn::make('example_en')->rules(['nullable', 'max:255'])->example('Hello, Amina!'),
            ImportColumn::make('example_so')->rules(['nullable', 'max:255'])->example('Salaan, Amina!'),
        ];
    }

    public function resolveRecord(): Item
    {
        $level = Level::firstOrCreate(
            ['code' => strtoupper(trim($this->data['level']))],
            ['title' => strtoupper(trim($this->data['level'])), 'status' => ContentStatus::Draft],
        );

        $unit = $level->units()->firstOrCreate(
            ['title' => trim($this->data['unit'])],
            ['status' => ContentStatus::Draft, 'sort_order' => $level->units()->max('sort_order') + 1],
        );

        $lesson = $unit->lessons()->firstOrCreate(
            ['title' => trim($this->data['lesson'])],
            ['status' => ContentStatus::Draft, 'sort_order' => $unit->lessons()->max('sort_order') + 1],
        );

        $item = Item::firstOrNew(['lesson_id' => $lesson->id, 'english' => trim($this->data['english'])]);

        if (! $item->exists) {
            $item->status = ContentStatus::Draft;
            $item->sort_order = $lesson->items()->max('sort_order') + 1;
        }

        return $item;
    }

    public static function getCompletedNotificationBody(Import $import): string
    {
        $body = 'Imported '.Number::format($import->successful_rows).' '.str('word')->plural($import->successful_rows).' as drafts.';

        if ($failed = $import->getFailedRowsCount()) {
            $body .= ' '.Number::format($failed).' '.str('row')->plural($failed).' failed. Download the error file to see why.';
        }

        return $body;
    }
}
