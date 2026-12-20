<?php

namespace App\Filament\Resources\PointBoosts;

use App\Filament\Resources\PointBoosts\Pages\ManagePointBoosts;
use App\Models\PointBoost;
use BackedEnum;
use Filament\Actions\DeleteAction;
use Filament\Actions\EditAction;
use Filament\Forms\Components\DateTimePicker;
use Filament\Forms\Components\TextInput;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;
use UnitEnum;

class PointBoostResource extends Resource
{
    protected static ?string $model = PointBoost::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedBolt;

    protected static string|UnitEnum|null $navigationGroup = 'Motivation';

    protected static ?int $navigationSort = 3;

    protected static ?string $modelLabel = 'double-points event';

    protected static ?string $navigationLabel = 'Double points';

    public static function form(Schema $schema): Schema
    {
        return $schema->components([
            TextInput::make('title')->required()->placeholder('Ramadan double points'),
            TextInput::make('multiplier')->integer()->minValue(2)->maxValue(5)->default(2)->required(),
            DateTimePicker::make('starts_at')->required(),
            DateTimePicker::make('ends_at')->required()->after('starts_at'),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->defaultSort('starts_at', 'desc')
            ->columns([
                TextColumn::make('title'),
                TextColumn::make('multiplier')->prefix('×'),
                TextColumn::make('starts_at')->dateTime(),
                TextColumn::make('ends_at')->dateTime(),
            ])
            ->recordActions([EditAction::make(), DeleteAction::make()]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ManagePointBoosts::route('/'),
        ];
    }
}
