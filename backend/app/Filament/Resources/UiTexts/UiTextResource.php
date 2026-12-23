<?php

namespace App\Filament\Resources\UiTexts;

use App\Filament\Resources\UiTexts\Pages\ManageUiTexts;
use App\Models\UiText;
use BackedEnum;
use Filament\Actions\DeleteAction;
use Filament\Actions\EditAction;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\TextInput;
use Filament\Resources\Resource;
use Filament\Schemas\Components\Utilities\Set;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;
use Illuminate\Support\Str;
use UnitEnum;

class UiTextResource extends Resource
{
    protected static ?string $model = UiText::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedChatBubbleLeftRight;

    protected static string|UnitEnum|null $navigationGroup = 'App';

    protected static ?int $navigationSort = 2;

    protected static ?string $modelLabel = 'app text';

    protected static ?string $navigationLabel = 'App texts';

    public static function form(Schema $schema): Schema
    {
        return $schema->components([
            Select::make('key')->label('Which text')->required()->unique(ignoreRecord: true)
                ->options(fn (?UiText $record) => self::keyOptions($record))
                ->searchable()
                ->live()
                ->afterStateUpdated(fn (?string $state, Set $set) => $set('value_so', $state ? UiText::defaults()[$state] ?? '' : ''))
                ->helperText('Search for the text as you see it in the app. Texts not in this list stay as they are.'),
            Textarea::make('value_so')->label('New text (Somali)')->required()
                ->helperText('Keep a word like :points as it is: the number goes there.'),
            TextInput::make('note')->label('Where it is used')->columnSpanFull(),
        ]);
    }

    /** @return array<string, string> key => "Text in the app (key)" */
    private static function keyOptions(?UiText $record): array
    {
        $texts = UiText::defaults();
        // An older text with a key the app does not know (any more).
        if ($record && ! isset($texts[$record->key])) {
            $texts[$record->key] = 'Not used in the app';
        }

        return collect($texts)->map(fn (string $text, string $key) => Str::limit($text, 70)." ({$key})")->all();
    }

    public static function table(Table $table): Table
    {
        return $table
            ->defaultSort('key')
            ->columns([
                TextColumn::make('key')->searchable()->fontFamily('mono'),
                TextColumn::make('value_so')->label('Somali')->searchable()->limit(60),
                TextColumn::make('default')->label('Normal text')->limit(60)
                    ->state(fn (UiText $record) => UiText::defaults()[$record->key] ?? 'Not used in the app'),
            ])
            ->recordActions([
                EditAction::make(),
                DeleteAction::make()->modalDescription('The app shows its normal text again.'),
            ]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ManageUiTexts::route('/'),
        ];
    }
}
