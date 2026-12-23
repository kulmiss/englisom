<?php

namespace App\Filament\Resources\Questions;

use App\Enums\QuestionType;
use App\Enums\QuizDirection;
use App\Filament\Resources\Items\ItemResource;
use App\Filament\Support\ContentActions;
use App\Models\Question;
use Filament\Actions\BulkActionGroup;
use Filament\Actions\CreateAction;
use Filament\Actions\DeleteAction;
use Filament\Actions\DeleteBulkAction;
use Filament\Actions\EditAction;
use Filament\Forms\Components\FileUpload;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\TagsInput;
use Filament\Forms\Components\Textarea;
use Filament\Schemas\Schema;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;

/**
 * Form and table for quiz questions. Used inside lessons and units.
 */
class QuestionForm
{
    public static function form(Schema $schema): Schema
    {
        return $schema->columns(2)->components([
            Select::make('type')->options(QuestionType::class)->required()->live(),
            Select::make('direction')->options(QuizDirection::class)->default(QuizDirection::EnglishToSomali)->required(),
            Textarea::make('prompt')->required()->columnSpanFull()
                ->helperText('The question the learner sees, or the sentence to build.'),
            TagsInput::make('options')
                ->label('Choices')
                ->helperText('Matching: write pairs as "English = Somali".')
                ->columnSpanFull(),
            TagsInput::make('answer')
                ->label('Correct answer')
                ->required()
                ->helperText('Sentence building: the words in the right order. Typing: you can add more than one accepted answer.')
                ->columnSpanFull(),
            Textarea::make('explanation_so')->label('Explanation (Somali)')->columnSpanFull(),
            Select::make('item_id')->label('Word (optional)')->relationship('item', 'english')->searchable(),
            FileUpload::make('audio_path')->label('Audio (listening)')
                ->disk('public')->directory('audio')->acceptedFileTypes(ItemResource::AUDIO_TYPES),
            ContentActions::statusField(),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->reorderable('sort_order')
            ->defaultSort('sort_order')
            ->columns([
                TextColumn::make('type')->badge(),
                TextColumn::make('direction'),
                TextColumn::make('prompt')->limit(50)->searchable(),
                TextColumn::make('answer')->formatStateUsing(fn (Question $record) => implode(' ', $record->answer ?? [])),
                ContentActions::statusColumn(),
            ])
            ->filters([ContentActions::deletedFilter()])
            ->headerActions([CreateAction::make()])
            ->recordActions([EditAction::make(), DeleteAction::make(), ContentActions::restore()])
            ->toolbarActions([
                BulkActionGroup::make([
                    ContentActions::publish(),
                    ContentActions::unpublish(),
                    DeleteBulkAction::make(),
                ]),
            ]);
    }
}
