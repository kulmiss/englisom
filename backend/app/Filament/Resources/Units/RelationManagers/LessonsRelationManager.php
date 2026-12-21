<?php

namespace App\Filament\Resources\Units\RelationManagers;

use App\Filament\Resources\Lessons\LessonResource;
use Filament\Actions\CreateAction;
use Filament\Resources\RelationManagers\RelationManager;
use Filament\Schemas\Schema;
use Filament\Tables\Table;

class LessonsRelationManager extends RelationManager
{
    protected static string $relationship = 'lessons';

    public function form(Schema $schema): Schema
    {
        return LessonResource::form($schema);
    }

    public function table(Table $table): Table
    {
        return LessonResource::table($table)->headerActions([CreateAction::make()]);
    }
}
