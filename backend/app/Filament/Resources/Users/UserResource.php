<?php

namespace App\Filament\Resources\Users;

use App\Filament\Resources\Users\Pages\EditUser;
use App\Filament\Resources\Users\Pages\ListUsers;
use App\Filament\Resources\Users\RelationManagers\PlusGrantsRelationManager;
use App\Models\User;
use App\Services\Streak;
use BackedEnum;
use Filament\Actions\ActionGroup;
use Filament\Actions\EditAction;
use Filament\Forms\Components\TextInput;
use Filament\Resources\Resource;
use Filament\Schemas\Components\Section;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\Filter;
use Filament\Tables\Filters\TernaryFilter;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Builder;
use UnitEnum;

/**
 * Learners. They sign up in the app, so there is no "create" here.
 */
class UserResource extends Resource
{
    protected static ?string $model = User::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedUsers;

    protected static string|UnitEnum|null $navigationGroup = 'Learners';

    protected static ?string $modelLabel = 'learner';

    protected static ?string $recordTitleAttribute = 'name';

    public static function canCreate(): bool
    {
        return false;
    }

    public static function form(Schema $schema): Schema
    {
        return $schema->components([
            Section::make('Profile')->columns(2)->schema([
                TextInput::make('name')->required(),
                TextInput::make('email')->disabled(),
                TextInput::make('avatar')->label('Geelo avatar'),
                TextInput::make('daily_goal')->integer()->minValue(1),
            ]),
            Section::make('Game')->columns(3)->schema([
                TextInput::make('points')->integer()->minValue(0),
                TextInput::make('streak_days')->integer()->minValue(0),
                TextInput::make('hearts')->integer()->minValue(0),
                TextInput::make('streak_freezes')->integer()->minValue(0),
            ]),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->defaultSort('created_at', 'desc')
            ->columns([
                TextColumn::make('name')->searchable(),
                TextColumn::make('email')->searchable()->copyable(),
                TextColumn::make('points')->numeric()->sortable(),
                // What the learner sees now: a lost streak keeps its old number saved.
                TextColumn::make('streak_days')->label('Streak')->sortable()->state(fn (User $record) => Streak::current($record)),
                TextColumn::make('plus_expires_at')->label('Plus until')->date()->sortable()->placeholder('Free')
                    ->color(fn (User $record) => $record->hasPlus() ? 'warning' : 'gray'),
                IconColumn::make('is_blocked')->label('Blocked')->boolean()->trueColor('danger')->falseIcon(''),
                TextColumn::make('last_active_at')->label('Last active')->since()->sortable(),
                TextColumn::make('created_at')->label('Joined')->date()->sortable()->toggleable(isToggledHiddenByDefault: true),
            ])
            ->filters([
                Filter::make('plus')->label('Has Plus')
                    ->query(fn (Builder $query) => $query->where('plus_expires_at', '>', now())),
                TernaryFilter::make('is_blocked')->label('Blocked'),
            ])
            ->recordActions([
                EditAction::make(),
                ActionGroup::make([
                    UserActions::grantPlus(),
                    UserActions::resetHearts(),
                    UserActions::toggleBlock(),
                ]),
            ]);
    }

    public static function getRelations(): array
    {
        return [PlusGrantsRelationManager::class];
    }

    public static function getPages(): array
    {
        return [
            'index' => ListUsers::route('/'),
            'edit' => EditUser::route('/{record}/edit'),
        ];
    }
}
