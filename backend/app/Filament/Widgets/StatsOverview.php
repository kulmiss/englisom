<?php

namespace App\Filament\Widgets;

use App\Models\DailyActivity;
use App\Models\DeletionRequest;
use App\Models\ErrorReport;
use App\Models\Item;
use App\Models\User;
use Filament\Support\Facades\FilamentTimezone;
use Filament\Widgets\StatsOverviewWidget;
use Filament\Widgets\StatsOverviewWidget\Stat;

/**
 * Key numbers at the top of the dashboard.
 */
class StatsOverview extends StatsOverviewWidget
{
    protected static ?int $sort = 1;

    protected function getStats(): array
    {
        // Learners' days are in their own time zone, mostly Somalia: the panel's time zone.
        $today = now(FilamentTimezone::get())->toDateString();
        $inbox = ErrorReport::where('status', 'open')->count() + DeletionRequest::where('status', 'pending')->count();

        return [
            Stat::make('Learners', number_format(User::count()))
                ->description(User::where('created_at', '>=', now()->subDays(7))->count().' new this week'),
            Stat::make('Active today', number_format(DailyActivity::whereDate('date', $today)->count())),
            Stat::make('Plus learners', number_format(User::where('plus_expires_at', '>', now())->count()))
                ->color('warning'),
            Stat::make('Lessons done today', number_format((int) DailyActivity::whereDate('date', $today)->sum('lessons_completed'))),
            Stat::make('Published words', number_format(Item::published()->count()))
                ->description(Item::where('status', 'draft')->count().' in draft'),
            Stat::make('Inbox', $inbox)
                ->description('Error reports and deletion requests')
                ->color($inbox > 0 ? 'danger' : 'gray'),
        ];
    }
}
