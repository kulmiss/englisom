<?php

namespace App\Filament\Widgets;

use App\Models\DailyActivity;
use App\Models\User;
use Filament\Support\Facades\FilamentTimezone;
use Filament\Widgets\ChartWidget;
use Illuminate\Support\Carbon;

/**
 * New and active learners for the last 30 days.
 */
class LearnersChart extends ChartWidget
{
    protected static ?int $sort = 2;

    protected ?string $heading = 'Learners, last 30 days';

    protected int|string|array $columnSpan = 'full';

    protected ?string $maxHeight = '260px';

    protected function getData(): array
    {
        // Days in the panel's time zone (Somalia), like the learners' days.
        $start = now(FilamentTimezone::get())->subDays(29)->startOfDay();

        $new = User::where('created_at', '>=', $start->copy()->utc())->get(['created_at'])
            ->countBy(fn (User $u) => $u->created_at->setTimezone($start->getTimezone())->toDateString());
        $active = DailyActivity::where('date', '>=', $start->toDateString())->get(['date'])
            ->countBy(fn (DailyActivity $a) => $a->date->toDateString());

        $days = collect(range(0, 29))->map(fn (int $i) => $start->copy()->addDays($i)->toDateString());

        return [
            'datasets' => [
                [
                    'label' => 'Active',
                    'data' => $days->map(fn ($d) => $active[$d] ?? 0)->all(),
                    'borderColor' => '#1B66D1',
                    'backgroundColor' => '#E4EFFD',
                    'fill' => true,
                ],
                [
                    'label' => 'New',
                    'data' => $days->map(fn ($d) => $new[$d] ?? 0)->all(),
                    'borderColor' => '#F2B544',
                    'backgroundColor' => 'transparent',
                ],
            ],
            'labels' => $days->map(fn ($d) => Carbon::parse($d)->format('M j'))->all(),
        ];
    }

    protected function getType(): string
    {
        return 'line';
    }
}
