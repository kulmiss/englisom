<?php

namespace App\Filament\Resources\Levels\RelationManagers;

use App\Filament\Resources\Units\UnitResource;
use Filament\Actions\CreateAction;
use Filament\Resources\RelationManagers\RelationManager;
use Filament\Schemas\Schema;
use Filament\Tables\Table;

class UnitsRelationManager extends RelationManager
{
    protected static string $relationship = 'units';

    public function form(Schema $schema): Schema
    {
        return UnitResource::form($schema);
    }

    public function table(Table $table): Table
    {
        return UnitResource::table($table)->headerActions([CreateAction::make()]);
    }
}
