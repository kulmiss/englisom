<?php

namespace App\Filament\Resources\ErrorReports;

use App\Filament\Resources\ErrorReports\Pages\ManageErrorReports;
use App\Filament\Resources\Items\ItemResource;
use App\Models\ErrorReport;
use BackedEnum;
use Filament\Actions\Action;
use Filament\Actions\BulkAction;
use Filament\Actions\DeleteAction;
use Filament\Resources\Resource;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;
use Illuminate\Support\Collection;
use UnitEnum;

/**
 * "Report error" messages that learners send about a word.
 */
class ErrorReportResource extends Resource
{
    protected static ?string $model = ErrorReport::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedFlag;

    protected static string|UnitEnum|null $navigationGroup = 'Inbox';

    protected static ?string $navigationLabel = 'Word error reports';

    public static function getNavigationBadge(): ?string
    {
        $open = ErrorReport::where('status', 'open')->count();

        return $open > 0 ? (string) $open : null;
    }

    public static function canCreate(): bool
    {
        return false;
    }

    public static function table(Table $table): Table
    {
        return $table
            ->defaultSort('created_at', 'desc')
            ->columns([
                TextColumn::make('item.english')->label('Word')->weight('bold'),
                TextColumn::make('item.somali')->label('Somali'),
                TextColumn::make('message')->wrap()->limit(120),
                TextColumn::make('user.name')->label('From'),
                TextColumn::make('status')->badge()->color(fn ($state) => $state === 'open' ? 'warning' : 'gray'),
                TextColumn::make('created_at')->since(),
            ])
            ->filters([
                SelectFilter::make('status')->options(['open' => 'Open', 'closed' => 'Closed'])->default('open'),
            ])
            ->recordActions([
                Action::make('openWord')
                    ->label('Fix word')
                    ->icon(Heroicon::OutlinedPencilSquare)
                    ->url(fn (ErrorReport $record) => $record->item && ! $record->item->trashed() ? ItemResource::getUrl('edit', ['record' => $record->item]) : null)
                    ->openUrlInNewTab(),
                Action::make('close')
                    ->icon(Heroicon::OutlinedCheck)
                    ->color('success')
                    ->visible(fn (ErrorReport $record) => $record->status === 'open')
                    ->action(fn (ErrorReport $record) => $record->update(['status' => 'closed'])),
                DeleteAction::make(),
            ])
            ->toolbarActions([
                BulkAction::make('closeAll')
                    ->label('Close selected')
                    ->action(fn (Collection $records) => $records->each->update(['status' => 'closed'])),
            ]);
    }

    public static function getPages(): array
    {
        return ['index' => ManageErrorReports::route('/')];
    }
}
