<?php

namespace App\Filament\Resources\Users;

use App\Models\PlusGrant;
use App\Models\Setting;
use App\Models\User;
use Filament\Actions\Action;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\TextInput;
use Filament\Notifications\Notification;
use Filament\Support\Icons\Heroicon;

/**
 * Buttons the admin uses on a learner: grant Plus, reset hearts, block.
 */
class UserActions
{
    public static function grantPlus(): Action
    {
        return Action::make('grantPlus')
            ->label('Grant Plus')
            ->icon(Heroicon::OutlinedStar)
            ->color('warning')
            ->schema([
                Select::make('plan')->options(['monthly' => 'Monthly', 'yearly' => 'Yearly'])->required()->live()
                    ->afterStateUpdated(fn ($state, $set) => $set('amount', Setting::get($state === 'yearly' ? 'plus_price_yearly' : 'plus_price_monthly'))),
                Select::make('payment_method')->options(['evc' => 'EVC Plus', 'zaad' => 'Zaad', 'other' => 'Other'])->required(),
                TextInput::make('payment_reference')->label('Payment reference / phone'),
                TextInput::make('amount')->label('Amount (USD)')->numeric(),
                Textarea::make('note'),
            ])
            ->action(function (User $record, array $data) {
                // A new grant starts when the current Plus ends, so paying early loses nothing.
                $start = $record->hasPlus() ? $record->plus_expires_at : now();
                $end = $data['plan'] === 'yearly' ? $start->copy()->addYear() : $start->copy()->addMonth();

                PlusGrant::create([...$data, 'user_id' => $record->id, 'starts_at' => $start, 'expires_at' => $end]);

                Notification::make()->title('Plus active until '.$end->toFormattedDateString())->success()->send();
            });
    }

    public static function resetHearts(): Action
    {
        return Action::make('resetHearts')
            ->label('Reset hearts')
            ->icon(Heroicon::OutlinedHeart)
            ->color('danger')
            ->requiresConfirmation()
            ->action(function (User $record) {
                $record->forceFill(['hearts' => Setting::get('hearts_max'), 'hearts_updated_at' => now()])->save();
                Notification::make()->title('Hearts are full again')->success()->send();
            });
    }

    public static function toggleBlock(): Action
    {
        return Action::make('toggleBlock')
            ->label(fn (User $record) => $record->is_blocked ? 'Unblock' : 'Block')
            ->icon(Heroicon::OutlinedNoSymbol)
            ->color(fn (User $record) => $record->is_blocked ? 'gray' : 'danger')
            ->requiresConfirmation()
            ->action(function (User $record) {
                $record->forceFill(['is_blocked' => ! $record->is_blocked])->save();

                // A blocked learner is logged out on every phone.
                if ($record->is_blocked) {
                    $record->tokens()->delete();
                }
            });
    }
}
