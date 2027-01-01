<?php

namespace Tests\Feature\Admin;

use App\Filament\Resources\Announcements\Pages\ManageAnnouncements;
use App\Filament\Resources\PointBoosts\Pages\ManagePointBoosts;
use App\Models\Announcement;
use App\Models\PointBoost;
use Filament\Actions\CreateAction;
use Livewire\Livewire;

/** The admin types times in Somalia time (UTC+3). The database keeps UTC. */
class AdminTimesTest extends AdminTestCase
{
    public function test_an_announcement_is_sent_at_the_somali_time_the_admin_typed(): void
    {
        Livewire::test(ManageAnnouncements::class)
            ->callAction(CreateAction::class, ['title_so' => 'Ciid', 'body_so' => 'Ciid wanaagsan', 'send_at' => '2027-03-20 10:00:00'])
            ->assertHasNoActionErrors();

        $this->assertSame('2027-03-20 07:00:00', Announcement::first()->send_at->utc()->toDateTimeString());
    }

    public function test_a_double_points_event_starts_at_somali_midnight(): void
    {
        Livewire::test(ManagePointBoosts::class)
            ->callAction(CreateAction::class, ['title' => 'Ramadan', 'multiplier' => 2, 'starts_at' => '2027-02-08 00:00:00', 'ends_at' => '2027-02-09 00:00:00'])
            ->assertHasNoActionErrors();

        $this->assertSame('2027-02-07 21:00:00', PointBoost::first()->starts_at->utc()->toDateTimeString());
    }
}
