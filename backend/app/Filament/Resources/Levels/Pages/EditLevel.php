<?php

namespace App\Filament\Resources\Levels\Pages;

use App\Filament\Resources\Levels\LevelResource;
use App\Models\Level;
use Filament\Actions\DeleteAction;
use Filament\Resources\Pages\EditRecord;

class EditLevel extends EditRecord
{
    protected static string $resource = LevelResource::class;

    protected function getHeaderActions(): array
    {
        // Deleting a level with units would delete all progress in it.
        // To hide a level, set it back to draft.
        return [
            DeleteAction::make()->hidden(fn (Level $record) => $record->units()->withTrashed()->exists()),
        ];
    }
}
