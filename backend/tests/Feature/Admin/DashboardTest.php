<?php

namespace Tests\Feature\Admin;

use App\Filament\Widgets\StatsOverview;
use App\Models\DailyActivity;
use App\Models\User;

class DashboardTest extends AdminTestCase
{
    public function test_active_today_counts_the_somali_day(): void
    {
        // 01:00 in Somalia, still yesterday in UTC.
        $this->travelTo(now('Africa/Mogadishu')->setTime(1, 0)->utc());
        $somaliToday = now('Africa/Mogadishu')->toDateString();
        DailyActivity::create(['user_id' => User::factory()->create()->id, 'date' => $somaliToday, 'points' => 10, 'lessons_completed' => 3]);

        $stats = collect((fn () => $this->getStats())->call(new StatsOverview))
            ->mapWithKeys(fn ($stat) => [$stat->getLabel() => $stat->getValue()]);

        $this->assertSame('1', $stats['Active today']);
        $this->assertSame('3', $stats['Lessons done today']);
    }
}
