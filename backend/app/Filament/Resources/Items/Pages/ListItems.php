<?php

namespace App\Filament\Resources\Items\Pages;

use App\Filament\Exports\ItemExporter;
use App\Filament\Imports\ItemImporter;
use App\Filament\Resources\Items\ItemResource;
use Filament\Actions\CreateAction;
use Filament\Actions\ExportAction;
use Filament\Actions\Exports\Enums\ExportFormat;
use Filament\Actions\ImportAction;
use Filament\Resources\Pages\ListRecords;

class ListItems extends ListRecords
{
    protected static string $resource = ItemResource::class;

    protected function getHeaderActions(): array
    {
        return [
            ImportAction::make()
                ->label('Import CSV')
                ->importer(ItemImporter::class)
                ->modalDescription('From Excel, use "Save as > CSV UTF-8" first. New words are saved as drafts.'),
            ExportAction::make()
                ->label('Export CSV')
                ->exporter(ItemExporter::class)
                ->formats([ExportFormat::Csv]),
            CreateAction::make(),
        ];
    }
}
