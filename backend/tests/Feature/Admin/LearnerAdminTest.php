<?php

namespace Tests\Feature\Admin;

use App\Filament\Pages\Settings;
use App\Filament\Resources\DeletionRequests\Pages\ManageDeletionRequests;
use App\Filament\Resources\ErrorReports\Pages\ManageErrorReports;
use App\Filament\Resources\Users\Pages\EditUser;
use App\Filament\Resources\Users\Pages\ListUsers;
use App\Models\DeletionRequest;
use App\Models\ErrorReport;
use App\Models\Item;
use App\Models\PlusGrant;
use App\Models\Setting;
use App\Models\User;
use App\Services\Streak;
use Filament\Actions\Testing\TestAction;
use Livewire\Livewire;
use Spatie\Activitylog\Models\Activity;

class LearnerAdminTest extends AdminTestCase
{
    public function test_every_admin_page_opens(): void
    {
        $user = User::factory()->create();

        foreach ([
            '/admin/users', "/admin/users/{$user->id}/edit", '/admin/error-reports', '/admin/deletion-requests',
            '/admin/badges', '/admin/shop-items', '/admin/point-boosts', '/admin/announcements', '/admin/ui-texts',
            '/admin/settings',
        ] as $url) {
            $this->get($url)->assertOk();
        }
    }

    public function test_the_admin_can_change_a_learners_points_and_streak(): void
    {
        $user = User::factory()->create(['name' => 'Hodan']);

        Livewire::test(EditUser::class, ['record' => $user->getRouteKey()])
            ->fillForm(['name' => 'Hodan Ali', 'points' => 500, 'streak_days' => 9, 'hearts' => 2, 'streak_freezes' => 1])
            ->call('save')
            ->assertHasNoFormErrors();

        $user->refresh();
        $this->assertSame('Hodan Ali', $user->name);
        $this->assertSame(500, $user->points);
        $this->assertSame(9, $user->streak_days);
        $this->assertSame(2, $user->hearts);
        $this->assertSame(1, $user->streak_freezes);
        $this->assertSame(9, Streak::current($user));
        $this->assertDatabaseHas('point_events', ['user_id' => $user->id, 'amount' => 500, 'reason' => 'admin_adjust']);
    }

    public function test_saving_a_learner_keeps_a_lost_streak_lost(): void
    {
        $user = User::factory()->create();
        $user->forceFill(['streak_days' => 9, 'last_streak_date' => now()->subDays(5)->toDateString()])->save();

        Livewire::test(EditUser::class, ['record' => $user->getRouteKey()])
            ->assertSchemaStateSet(['streak_days' => 0])
            ->fillForm(['name' => 'New name'])
            ->call('save')
            ->assertHasNoFormErrors();

        $this->assertSame(0, Streak::current($user->fresh()));
    }

    public function test_the_learner_list_shows_a_lost_streak_as_0(): void
    {
        $user = User::factory()->create();
        $user->forceFill(['streak_days' => 9, 'last_streak_date' => now()->subDays(5)->toDateString()])->save();

        Livewire::test(ListUsers::class)->assertTableColumnStateSet('streak_days', 0, $user);
    }

    public function test_grant_plus_for_a_month(): void
    {
        $user = User::factory()->create();

        Livewire::test(ListUsers::class)
            ->callAction(TestAction::make('grantPlus')->table($user), data: [
                'plan' => 'monthly', 'payment_method' => 'evc', 'payment_reference' => '615000000', 'amount' => 3,
            ])
            ->assertHasNoActionErrors();

        $user->refresh();
        $this->assertTrue($user->hasPlus());
        $this->assertTrue($user->plus_expires_at->between(now()->addDays(27), now()->addDays(32)));
        $this->assertSame(1, $user->plusGrants()->count());
    }

    public function test_paying_early_adds_time_after_the_current_plus(): void
    {
        $user = User::factory()->create();
        $user->forceFill(['plus_expires_at' => now()->addDays(10)])->save();

        Livewire::test(ListUsers::class)
            ->callAction(TestAction::make('grantPlus')->table($user), data: ['plan' => 'monthly', 'payment_method' => 'zaad']);

        $this->assertTrue($user->fresh()->plus_expires_at->greaterThan(now()->addDays(37)));
    }

    public function test_reset_hearts_and_block(): void
    {
        $user = User::factory()->create();
        $user->forceFill(['hearts' => 0])->save();
        $user->createToken('phone');

        Livewire::test(ListUsers::class)
            ->callAction(TestAction::make('resetHearts')->table($user))
            ->callAction(TestAction::make('toggleBlock')->table($user));

        $user->refresh();
        $this->assertSame(Setting::get('hearts_max'), $user->hearts);
        $this->assertTrue($user->is_blocked);
        $this->assertSame(0, $user->tokens()->count());
    }

    public function test_approving_a_deletion_request_deletes_the_learner(): void
    {
        $user = User::factory()->create();
        $request = DeletionRequest::create(['user_id' => $user->id, 'email' => $user->email]);

        Livewire::test(ManageDeletionRequests::class)
            ->callAction(TestAction::make('approve')->table($request));

        $this->assertModelMissing($user);
        $this->assertSame('approved', $request->fresh()->status);
    }

    public function test_a_deleted_account_leaves_no_email_or_name_but_keeps_plus_payments(): void
    {
        $user = User::factory()->create(['name' => 'Amina Secret', 'email' => 'amina@example.com']);
        $user->update(['name' => 'Amina Changed']); // writes an activity log entry
        PlusGrant::create(['user_id' => $user->id, 'plan' => 'monthly', 'amount' => 3, 'starts_at' => now(), 'expires_at' => now()->addMonth()]);
        $request = DeletionRequest::create(['user_id' => $user->id, 'email' => $user->email, 'reason' => 'bye']);

        Livewire::test(ManageDeletionRequests::class)
            ->callAction(TestAction::make('approve')->table($request));

        $this->assertStringNotContainsString('amina', $request->fresh()->email);
        $this->assertNull($request->fresh()->reason);
        $this->assertSame(0, Activity::where('subject_type', $user->getMorphClass())->where('subject_id', $user->id)->count());
        $this->assertSame(1, PlusGrant::whereNull('user_id')->count());
    }

    public function test_closing_an_error_report(): void
    {
        $report = ErrorReport::create(['item_id' => Item::factory()->create()->id, 'message' => 'Wrong spelling']);

        Livewire::test(ManageErrorReports::class)
            ->assertCanSeeTableRecords([$report])
            ->callAction(TestAction::make('close')->table($report));

        $this->assertSame('closed', $report->fresh()->status);
    }

    public function test_settings_page_saves(): void
    {
        Livewire::test(Settings::class)
            ->fillForm(['hearts_max' => 8, 'whatsapp_number' => '+252610000000', 'features.leagues' => true])
            ->call('save')
            ->assertHasNoFormErrors();

        $this->assertSame(8, Setting::get('hearts_max'));
        $this->assertSame('+252610000000', Setting::get('whatsapp_number'));
        $this->assertTrue(Setting::get('features')['leagues']);
    }
}
