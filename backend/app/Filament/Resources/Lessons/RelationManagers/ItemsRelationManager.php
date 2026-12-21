<?php

namespace App\Filament\Resources\Lessons\RelationManagers;

use App\Filament\Resources\Items\ItemResource;
use Filament\Actions\CreateAction;
use Filament\Resources\RelationManagers\RelationManager;
use Filament\Schemas\Schema;
use Filament\Tables\Table;

class ItemsRelationManager extends RelationManager
{
    protected static string $relationship = 'items';

    protected static ?string $title = 'Words & phrases';

    protected static ?string $modelLabel = 'word or phrase';

    public function form(Schema $schema): Schema
    {
        return ItemResource::form($schema);
    }

    public function table(Table $table): Table
    {
        return ItemResource::table($table)->headerActions([CreateAction::make()]);
    }
}
