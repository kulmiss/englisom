<?php

namespace App\Filament\Resources\Items;

use App\Enums\ItemType;
use App\Filament\Resources\Items\Pages\CreateItem;
use App\Filament\Resources\Items\Pages\EditItem;
use App\Filament\Resources\Items\Pages\ListItems;
use App\Filament\Support\ContentActions;
use App\Filament\Support\ImageUpload;
use App\Models\Item;
use BackedEnum;
use Filament\Actions\BulkActionGroup;
use Filament\Actions\DeleteBulkAction;
use Filament\Actions\EditAction;
use Filament\Forms\Components\FileUpload;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\TextInput;
use Filament\Resources\RelationManagers\RelationManager;
use Filament\Resources\Resource;
use Filament\Schemas\Components\Section;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\ImageColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;
use UnitEnum;

/**
 * Words and phrases.
 */
class ItemResource extends Resource
{
    protected static ?string $model = Item::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedLanguage;

    protected static string|UnitEnum|null $navigationGroup = 'Content';

    protected static ?int $navigationSort = 4;

    protected static ?string $navigationLabel = 'Words & phrases';

    protected static ?string $modelLabel = 'word or phrase';

    protected static ?string $recordTitleAttribute = 'english';

    /** Audio files: Opus in an OGG file. */
    public const AUDIO_TYPES = ['audio/ogg', 'audio/opus', 'application/ogg', 'video/ogg'];

    /** KB. A word or sentence is a few seconds (about 20 KB): phones download every file for offline lessons. */
    public const AUDIO_MAX_KB = 500;

    public static function form(Schema $schema): Schema
    {
        return $schema->components([
            Section::make('Word')->columns(2)->schema([
                Select::make('lesson_id')
                    ->relationship('lesson', 'title')
                    ->searchable()->preload()
                    ->required()
                    ->hidden(fn ($livewire) => $livewire instanceof RelationManager),
                Select::make('type')->options(ItemType::class)->default(ItemType::Word)->required(),
                TextInput::make('english')->required(),
                TextInput::make('somali')->required(),
                TextInput::make('pronunciation_so')
                    ->label('Pronunciation (Somali letters)')
                    ->placeholder('He-loo'),
                ContentActions::statusField(),
                ContentActions::premiumField(),
            ]),
            Section::make('Example sentence')->columns(2)->schema([
                TextInput::make('example_en')->label('English')->helperText('Use Somali names, like Amina or Axmed.'),
                TextInput::make('example_so')->label('Somali'),
            ]),
            Section::make('Audio and image')->columns(2)->schema([
                FileUpload::make('audio_path')->label('Audio (normal)')
                    ->disk('public')->directory('audio')->acceptedFileTypes(self::AUDIO_TYPES)->maxSize(self::AUDIO_MAX_KB),
                FileUpload::make('audio_slow_path')->label('Audio (slow)')
                    ->disk('public')->directory('audio')->acceptedFileTypes(self::AUDIO_TYPES)->maxSize(self::AUDIO_MAX_KB),
                FileUpload::make('example_audio_path')->label('Example sentence audio')
                    ->disk('public')->directory('audio')->acceptedFileTypes(self::AUDIO_TYPES)->maxSize(self::AUDIO_MAX_KB),
                ImageUpload::make('image_path', 'images')->label('Image (nouns only)'),
            ]),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->reorderable('sort_order')
            ->defaultSort('sort_order')
            ->columns([
                ImageColumn::make('image_path')->label('')->disk('public')->square()->imageSize(36),
                TextColumn::make('english')->searchable()->weight('bold'),
                TextColumn::make('somali')->searchable(),
                TextColumn::make('lesson.title')->label('Lesson')->hidden(fn ($livewire) => $livewire instanceof RelationManager),
                TextColumn::make('type')->badge(),
                TextColumn::make('audio_path')->label('Audio')->formatStateUsing(fn ($state) => $state ? 'Yes' : '')->placeholder('Missing'),
                ContentActions::statusColumn(),
            ])
            ->filters([
                SelectFilter::make('lesson')->relationship('lesson', 'title')->searchable()->preload(),
                SelectFilter::make('type')->options(ItemType::class),
                ContentActions::statusFilter(),
                ContentActions::deletedFilter(),
            ])
            ->recordActions([EditAction::make()->hidden(fn ($record) => $record->trashed()), ContentActions::restore()])
            ->toolbarActions([
                BulkActionGroup::make([
                    ContentActions::publish(),
                    ContentActions::unpublish(),
                    DeleteBulkAction::make(),
                ]),
            ]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ListItems::route('/'),
            'create' => CreateItem::route('/create'),
            'edit' => EditItem::route('/{record}/edit'),
        ];
    }
}
