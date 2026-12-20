<?php

namespace App\Filament\Resources\Badges;

use App\Filament\Resources\Badges\Pages\ManageBadges;
use App\Models\Badge;
use BackedEnum;
use Filament\Actions\DeleteAction;
use Filament\Actions\EditAction;
use Filament\Forms\Components\FileUpload;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\ImageColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;
use UnitEnum;

class BadgeResource extends Resource
{
    protected static ?string $model = Badge::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedTrophy;

    protected static string|UnitEnum|null $navigationGroup = 'Motivation';

    protected static ?int $navigationSort = 1;

    public static function form(Schema $schema): Schema
    {
        return $schema->components([
            TextInput::make('key')->required()->unique(ignoreRecord: true)->helperText('A short id, like streak_7.'),
            TextInput::make('title_so')->label('Title (Somali)')->required(),
            TextInput::make('description_so')->label('Description (Somali)')->columnSpanFull(),
            Select::make('rule')->options([
                'streak_days' => 'Streak days',
                'lessons_completed' => 'Lessons completed',
                'words_learned' => 'Words learned',
                'points' => 'Total points',
            ])->required(),
            TextInput::make('threshold')->label('Earned at')->integer()->minValue(1)->required(),
            FileUpload::make('icon_path')->label('Icon')->image()->disk('public')->directory('badges'),
            Toggle::make('is_active')->label('Active')->default(true),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->reorderable('sort_order')
            ->defaultSort('sort_order')
            ->columns([
                ImageColumn::make('icon_path')->label('')->disk('public')->imageSize(32),
                TextColumn::make('title_so')->label('Badge'),
                TextColumn::make('rule')->badge(),
                TextColumn::make('threshold')->label('Earned at'),
                TextColumn::make('users_count')->counts('users')->label('Learners'),
                IconColumn::make('is_active')->boolean(),
            ])
            ->recordActions([EditAction::make(), DeleteAction::make()]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ManageBadges::route('/'),
        ];
    }
}
