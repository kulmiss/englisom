<?php

namespace App\Filament\Support;

use App\Enums\ContentStatus;
use Filament\Actions\BulkAction;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\Toggle;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Illuminate\Support\Collection;

/**
 * Small pieces used by every content table and form (status, premium, publish).
 */
class ContentActions
{
    public static function publish(): BulkAction
    {
        return BulkAction::make('publish')
            ->label('Publish')
            ->icon(Heroicon::OutlinedCheckCircle)
            ->color('success')
            ->action(fn (Collection $records) => $records->each->update(['status' => ContentStatus::Published]))
            ->deselectRecordsAfterCompletion();
    }

    public static function unpublish(): BulkAction
    {
        return BulkAction::make('unpublish')
            ->label('Back to draft')
            ->icon(Heroicon::OutlinedPencilSquare)
            ->action(fn (Collection $records) => $records->each->update(['status' => ContentStatus::Draft]))
            ->deselectRecordsAfterCompletion();
    }

    public static function statusField(): Select
    {
        return Select::make('status')
            ->options(ContentStatus::class)
            ->default(ContentStatus::Draft)
            ->required();
    }

    public static function premiumField(): Toggle
    {
        return Toggle::make('is_premium')
            ->label('Plus only')
            ->helperText('Only EngliSom Plus learners can open it.');
    }

    public static function statusColumn(): TextColumn
    {
        return TextColumn::make('status')->badge();
    }

    public static function premiumColumn(): IconColumn
    {
        return IconColumn::make('is_premium')->label('Plus')->boolean();
    }

    public static function statusFilter(): SelectFilter
    {
        return SelectFilter::make('status')->options(ContentStatus::class);
    }
}
