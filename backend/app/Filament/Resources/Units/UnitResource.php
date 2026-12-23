<?php

namespace App\Filament\Resources\Units;

use App\Filament\Resources\Units\Pages\CreateUnit;
use App\Filament\Resources\Units\Pages\EditUnit;
use App\Filament\Resources\Units\Pages\ListUnits;
use App\Filament\Resources\Units\RelationManagers\LessonsRelationManager;
use App\Filament\Resources\Units\RelationManagers\UnitTestQuestionsRelationManager;
use App\Filament\Support\ContentActions;
use App\Filament\Support\ImageUpload;
use App\Models\Unit;
use BackedEnum;
use Filament\Actions\BulkActionGroup;
use Filament\Actions\DeleteBulkAction;
use Filament\Actions\EditAction;
use Filament\Forms\Components\CheckboxList;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\TextInput;
use Filament\Resources\RelationManagers\RelationManager;
use Filament\Resources\Resource;
use Filament\Schemas\Components\Section;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;
use UnitEnum;

/**
 * Units are topics inside a level, for example "Greetings".
 */
class UnitResource extends Resource
{
    protected static ?string $model = Unit::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedSquares2x2;

    protected static string|UnitEnum|null $navigationGroup = 'Content';

    protected static ?int $navigationSort = 2;

    protected static ?string $recordTitleAttribute = 'title';

    /** The reasons a learner can pick in onboarding. */
    public const LEARNING_REASONS = [
        'work' => 'Work',
        'study' => 'Study',
        'travel' => 'Travel',
        'family' => 'Family and friends',
        'fun' => 'Fun',
    ];

    public static function form(Schema $schema): Schema
    {
        return $schema->components([
            Section::make('Unit')->columns(2)->schema([
                Select::make('level_id')
                    ->relationship('level', 'title')
                    ->required()
                    ->hidden(fn ($livewire) => $livewire instanceof RelationManager),
                TextInput::make('title')->required(),
                TextInput::make('title_so')->label('Title (Somali)'),
                ContentActions::statusField(),
                ContentActions::premiumField(),
                TextInput::make('pass_mark')
                    ->label('Unit test pass mark (%)')
                    ->numeric()->minValue(1)->maxValue(100)
                    ->helperText('Empty = use the default from Settings.'),
                Textarea::make('description_so')->label('Description (Somali)')->columnSpanFull(),
            ]),
            Section::make('Grammar tip and topics')->columns(2)->schema([
                Textarea::make('grammar_tip_so')->label('Grammar tip card (Somali)')->rows(5)->columnSpanFull(),
                CheckboxList::make('learning_reasons')
                    ->label('Show first for learners who learn for')
                    ->options(self::LEARNING_REASONS)
                    ->columns(2),
                ImageUpload::make('image_path', 'units')->label('Image'),
            ]),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->reorderable('sort_order')
            ->defaultSort('sort_order')
            ->columns([
                TextColumn::make('level.code')->label('Level')->hidden(fn ($livewire) => $livewire instanceof RelationManager),
                TextColumn::make('title')->searchable(),
                TextColumn::make('title_so')->label('Somali'),
                TextColumn::make('lessons_count')->counts('lessons')->label('Lessons'),
                ContentActions::premiumColumn(),
                ContentActions::statusColumn(),
            ])
            ->filters([
                SelectFilter::make('level')->relationship('level', 'title'),
                ContentActions::statusFilter(),
                ContentActions::deletedFilter(),
            ])
            ->recordActions([EditAction::make()->url(fn (Unit $record) => static::getUrl('edit', ['record' => $record]))->hidden(fn ($record) => $record->trashed()), ContentActions::restore()])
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
        return [LessonsRelationManager::class, UnitTestQuestionsRelationManager::class];
    }

    public static function getPages(): array
    {
        return [
            'index' => ListUnits::route('/'),
            'create' => CreateUnit::route('/create'),
            'edit' => EditUnit::route('/{record}/edit'),
        ];
    }
}
