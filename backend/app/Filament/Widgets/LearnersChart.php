<?php

namespace App\Filament\Widgets;

use App\Models\DailyActivity;
use App\Models\User;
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
        $start = now()->subDays(29)->startOfDay();

        $new = User::where('created_at', '>=', $start)->get(['created_at'])
            ->countBy(fn (User $u) => $u->created_at->toDateString());
        $active = DailyActivity::where('date', '>=', $start->toDateString())->get(['date'])
            ->countBy(fn (DailyActivity $a) => $a->date->toDateString());

        $days = collect(range(0, 29))->map(fn (int $i) => $start->copy()->addDays($i)->toDateString());

        return [
            'datasets' => [
                [
                    'label' => 'Active',
                    'data' => $days->map(fn ($d) => $active[$d] ?? 0)->all(),
                    'borderColor' => '#5B4CF0',
                    'backgroundColor' => '#EEEBFF',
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
