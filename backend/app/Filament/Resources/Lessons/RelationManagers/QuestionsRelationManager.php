<?php

namespace App\Filament\Resources\Lessons\RelationManagers;

use App\Filament\Resources\Questions\QuestionForm;
use Filament\Resources\RelationManagers\RelationManager;
use Filament\Schemas\Schema;
use Filament\Tables\Table;

class QuestionsRelationManager extends RelationManager
{
    protected static string $relationship = 'questions';

    public function form(Schema $schema): Schema
    {
        return QuestionForm::form($schema);
    }

    public function table(Table $table): Table
    {
        return QuestionForm::table($table);
    }
}
