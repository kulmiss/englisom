<?php

namespace App\Filament\Resources\Units\RelationManagers;

use App\Filament\Resources\Questions\QuestionForm;
use Filament\Resources\RelationManagers\RelationManager;
use Filament\Schemas\Schema;
use Filament\Tables\Table;

class UnitTestQuestionsRelationManager extends RelationManager
{
    protected static string $relationship = 'questions';

    protected static ?string $title = 'Unit test questions';

    protected static ?string $modelLabel = 'question';

    public function form(Schema $schema): Schema
    {
        return QuestionForm::form($schema);
    }

    public function table(Table $table): Table
    {
        return QuestionForm::table($table);
    }
}
