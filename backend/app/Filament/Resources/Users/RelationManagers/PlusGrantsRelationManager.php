<?php

namespace App\Filament\Resources\Users\RelationManagers;

use Filament\Actions\DeleteAction;
use Filament\Resources\RelationManagers\RelationManager;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;

/**
 * The learner's Plus payments. Use "Grant Plus" at the top to add one.
 */
class PlusGrantsRelationManager extends RelationManager
{
    protected static string $relationship = 'plusGrants';

    protected static ?string $title = 'Plus payments';

    public function table(Table $table): Table
    {
        return $table
            ->defaultSort('expires_at', 'desc')
            ->columns([
                TextColumn::make('plan')->badge(),
                TextColumn::make('payment_method')->label('Paid with'),
                TextColumn::make('payment_reference')->label('Reference'),
                TextColumn::make('amount')->money('USD'),
                TextColumn::make('starts_at')->date(),
                TextColumn::make('expires_at')->date(),
            ])
            ->recordActions([DeleteAction::make()]);
    }
}
