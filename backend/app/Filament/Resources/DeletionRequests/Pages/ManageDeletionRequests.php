<?php

namespace App\Filament\Resources\DeletionRequests\Pages;

use App\Filament\Resources\DeletionRequests\DeletionRequestResource;
use Filament\Resources\Pages\ManageRecords;

class ManageDeletionRequests extends ManageRecords
{
    protected static string $resource = DeletionRequestResource::class;
}
