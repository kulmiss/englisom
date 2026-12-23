<?php

namespace App\Filament\Resources\Lessons;

use App\Filament\Resources\Lessons\Pages\CreateLesson;
use App\Filament\Resources\Lessons\Pages\EditLesson;
use App\Filament\Resources\Lessons\Pages\ListLessons;
use App\Filament\Resources\Lessons\RelationManagers\ItemsRelationManager;
use App\Filament\Resources\Lessons\RelationManagers\QuestionsRelationManager;
use App\Filament\Support\ContentActions;
use App\Models\Lesson;
use BackedEnum;
use Filament\Actions\BulkActionGroup;
use Filament\Actions\DeleteBulkAction;
use Filament\Actions\EditAction;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\TextInput;
use Filament\Resources\RelationManagers\RelationManager;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;
use UnitEnum;

class LessonResource extends Resource
{
    protected static ?string $model = Lesson::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedBookOpen;

    protected static string|UnitEnum|null $navigationGroup = 'Content';

    protected static ?int $navigationSort = 3;

    protected static ?string $recordTitleAttribute = 'title';

    public static function form(Schema $schema): Schema
    {
        return $schema->components([
            Select::make('unit_id')
                ->relationship('unit', 'title')
                ->searchable()->preload()
                ->required()
                ->hidden(fn ($livewire) => $livewire instanceof RelationManager),
            TextInput::make('title')->required(),
            TextInput::make('title_so')->label('Title (Somali)'),
            TextInput::make('question_count')
                ->label('Lesson length (questions)')
                ->numeric()->minValue(3)->maxValue(50)
                ->helperText('Empty = use the default from Settings.'),
            ContentActions::statusField(),
            ContentActions::premiumField(),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->reorderable('sort_order')
            ->defaultSort('sort_order')
            ->columns([
                TextColumn::make('unit.title')->label('Unit')->hidden(fn ($livewire) => $livewire instanceof RelationManager),
                TextColumn::make('title')->searchable(),
                TextColumn::make('title_so')->label('Somali'),
                TextColumn::make('items_count')->counts('items')->label('Words'),
                ContentActions::premiumColumn(),
                ContentActions::statusColumn(),
            ])
            ->filters([
                SelectFilter::make('unit')->relationship('unit', 'title'),
                ContentActions::statusFilter(),
                ContentActions::deletedFilter(),
            ])
            ->recordActions([EditAction::make()->url(fn (Lesson $record) => static::getUrl('edit', ['record' => $record]))->hidden(fn ($record) => $record->trashed()), ContentActions::restore()])
            ->toolbarActions([
                BulkActionGroup::make([
                    ContentActions::publish(),
                    ContentActions::unpublish(),
                    DeleteBulkAction::make(),
                ]),
            ]);
    }

    public static function getRelations(): array
    {
        return [ItemsRelationManager::class, QuestionsRelationManager::class];
    }

    public static function getPages(): array
    {
        return [
            'index' => ListLessons::route('/'),
            'create' => CreateLesson::route('/create'),
            'edit' => EditLesson::route('/{record}/edit'),
        ];
    }
}
