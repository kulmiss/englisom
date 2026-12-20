<?php

namespace App\Filament\Exports;

use App\Models\Item;
use Filament\Actions\Exports\ExportColumn;
use Filament\Actions\Exports\Exporter;
use Filament\Actions\Exports\Models\Export;
use Illuminate\Support\Number;

/**
 * Export words to CSV. The columns match the import, so you can
 * export, edit in Excel, and import again.
 */
class ItemExporter extends Exporter
{
    protected static ?string $model = Item::class;

    public static function getColumns(): array
    {
        return [
            ExportColumn::make('lesson.unit.level.code')->label('level'),
            ExportColumn::make('lesson.unit.title')->label('unit'),
            ExportColumn::make('lesson.title')->label('lesson'),
            ExportColumn::make('type')->formatStateUsing(fn ($state) => $state?->value),
            ExportColumn::make('english'),
            ExportColumn::make('somali'),
            ExportColumn::make('pronunciation_so'),
            ExportColumn::make('example_en'),
            ExportColumn::make('example_so'),
            ExportColumn::make('status')->formatStateUsing(fn ($state) => $state?->value),
            ExportColumn::make('audio_path')->label('audio'),
            ExportColumn::make('image_path')->label('image'),
        ];
    }

    public static function getCompletedNotificationBody(Export $export): string
    {
        return 'Exported '.Number::format($export->successful_rows).' '.str('word')->plural($export->successful_rows).'.';
    }
}
