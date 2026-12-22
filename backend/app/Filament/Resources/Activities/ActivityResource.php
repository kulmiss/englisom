<?php

namespace App\Filament\Resources\Activities;

use App\Filament\Resources\Activities\Pages\ListActivities;
use BackedEnum;
use Filament\Actions\ViewAction;
use Filament\Infolists\Components\KeyValueEntry;
use Filament\Infolists\Components\TextEntry;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;
use Spatie\Activitylog\Models\Activity;
use UnitEnum;

/**
 * Activity log: who changed what, and when. Read only.
 */
class ActivityResource extends Resource
{
    protected static ?string $model = Activity::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedClock;

    protected static string|UnitEnum|null $navigationGroup = 'App';

    protected static ?int $navigationSort = 9;

    protected static ?string $navigationLabel = 'Activity log';

    public static function canCreate(): bool
    {
        return false;
    }

    public static function infolist(Schema $schema): Schema
    {
        return $schema->columns(2)->components([
            TextEntry::make('description')->label('Action'),
            TextEntry::make('subject_type')->label('What')->formatStateUsing(fn ($state) => class_basename($state)),
            TextEntry::make('subject_id')->label('Id'),
            TextEntry::make('created_at')->dateTime(),
            KeyValueEntry::make('properties.old')->label('Before')->columnSpanFull(),
            KeyValueEntry::make('properties.attributes')->label('After')->columnSpanFull(),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->defaultSort('created_at', 'desc')
            ->columns([
                TextColumn::make('created_at')->label('When')->dateTime()->sortable(),
                TextColumn::make('causer.name')->label('Who')->placeholder('App / system'),
                TextColumn::make('description')->label('Action')->badge(),
                TextColumn::make('subject_type')->label('What')->formatStateUsing(fn ($state) => class_basename($state)),
                TextColumn::make('subject_id')->label('Id'),
            ])
            ->filters([
                SelectFilter::make('description')->label('Action')
                    ->options(['created' => 'Created', 'updated' => 'Updated', 'deleted' => 'Deleted']),
            ])
            ->recordActions([ViewAction::make()]);
    }

    public static function getPages(): array
    {
        return ['index' => ListActivities::route('/')];
    }
}
