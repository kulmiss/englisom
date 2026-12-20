<?php

namespace App\Filament\Resources\PointBoosts\Pages;

use App\Filament\Resources\PointBoosts\PointBoostResource;
use Filament\Actions\CreateAction;
use Filament\Resources\Pages\ManageRecords;

class ManagePointBoosts extends ManageRecords
{
    protected static string $resource = PointBoostResource::class;

    protected function getHeaderActions(): array
    {
        return [CreateAction::make()];
    }
}
