<?php

namespace App\Filament\Resources\Questions;

use App\Enums\QuestionType;
use App\Enums\QuizDirection;
use App\Filament\Resources\Items\ItemResource;
use App\Filament\Support\ContentActions;
use App\Models\Lesson;
use App\Models\Question;
use App\Models\Unit;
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
use Illuminate\Database\Eloquent\Builder;

/**
 * Form and table for quiz questions. Used inside lessons and units.
 */
class QuestionForm
{
    /** The words a question in this lesson or unit may be about. */
    public static function wordsOf(Builder $query, mixed $livewire): Builder
    {
        $owner = method_exists($livewire, 'getOwnerRecord') ? $livewire->getOwnerRecord() : null;

        return match (true) {
            $owner instanceof Lesson => $query->where('lesson_id', $owner->id),
            $owner instanceof Unit => $query->whereIn('lesson_id', $owner->lessons()->select('id')),
            default => $query,
        };
    }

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
            // Only words of this lesson (or of this unit, for a unit test):
            // the app sends the word with the answer, and the server leaves
            // out answers about words from elsewhere.
            Select::make('item_id')->label('Word (optional)')
                ->relationship('item', 'english', fn (Builder $query, $livewire) => self::wordsOf($query, $livewire))
                ->searchable()->preload(),
            FileUpload::make('audio_path')->label('Audio (listening)')
                ->disk('public')->directory('audio')->acceptedFileTypes(ItemResource::AUDIO_TYPES)->maxSize(ItemResource::AUDIO_MAX_KB),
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
