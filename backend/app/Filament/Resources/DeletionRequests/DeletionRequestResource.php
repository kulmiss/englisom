<?php

namespace App\Filament\Resources\DeletionRequests;

use App\Filament\Resources\DeletionRequests\Pages\ManageDeletionRequests;
use App\Models\DeletionRequest;
use BackedEnum;
use Filament\Actions\Action;
use Filament\Resources\Resource;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;
use Illuminate\Support\Facades\DB;
use Spatie\Activitylog\Models\Activity;
use UnitEnum;

/**
 * Learners ask to delete their account. The admin approves or rejects.
 */
class DeletionRequestResource extends Resource
{
    protected static ?string $model = DeletionRequest::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedUserMinus;

    protected static string|UnitEnum|null $navigationGroup = 'Inbox';

    protected static ?string $navigationLabel = 'Account deletion';

    public static function getNavigationBadge(): ?string
    {
        $pending = DeletionRequest::where('status', 'pending')->count();

        return $pending > 0 ? (string) $pending : null;
    }

    public static function canCreate(): bool
    {
        return false;
    }

    public static function approve(DeletionRequest $request): void
    {
        DB::transaction(function () use ($request) {
            if ($user = $request->user) {
                $user->tokens()->delete();
                $user->delete();
                // The activity log keeps old names (also in the "deleted" entry
                // just written): remove the learner's entries too.
                Activity::where('subject_type', $user->getMorphClass())->where('subject_id', $user->id)->delete();
            }
            // Keep that a request was handled, but not who asked (privacy).
            $request->update([
                'status' => 'approved',
                'handled_at' => now(),
                'email' => 'deleted-'.$request->id.'@deleted.invalid',
                'reason' => null,
            ]);
        });
    }

    public static function table(Table $table): Table
    {
        return $table
            ->defaultSort('created_at', 'desc')
            ->columns([
                TextColumn::make('email')->searchable(),
                TextColumn::make('reason')->wrap()->limit(120),
                TextColumn::make('status')->badge()->color(fn ($state) => match ($state) {
                    'pending' => 'warning',
                    'approved' => 'danger',
                    default => 'gray',
                }),
                TextColumn::make('created_at')->label('Asked')->since(),
                TextColumn::make('handled_at')->dateTime()->placeholder('-'),
            ])
            ->filters([
                SelectFilter::make('status')->options(['pending' => 'Pending', 'approved' => 'Approved', 'rejected' => 'Rejected'])->default('pending'),
            ])
            ->recordActions([
                Action::make('approve')
                    ->label('Approve and delete account')
                    ->color('danger')
                    ->icon(Heroicon::OutlinedTrash)
                    ->requiresConfirmation()
                    ->modalDescription('This deletes the learner and all their progress. It cannot be undone.')
                    ->visible(fn (DeletionRequest $record) => $record->status === 'pending')
                    ->action(fn (DeletionRequest $record) => static::approve($record)),
                Action::make('reject')
                    ->color('gray')
                    ->requiresConfirmation()
                    ->visible(fn (DeletionRequest $record) => $record->status === 'pending')
                    ->action(fn (DeletionRequest $record) => $record->update(['status' => 'rejected', 'handled_at' => now()])),
            ]);
    }

    public static function getPages(): array
    {
        return ['index' => ManageDeletionRequests::route('/')];
    }
}
