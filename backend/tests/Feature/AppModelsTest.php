<?php

namespace Tests\Feature;

use App\Models\PlusGrant;
use App\Models\PointBoost;
use App\Models\Setting;
use App\Models\User;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class AppModelsTest extends TestCase
{
    use RefreshDatabase;

    public function test_settings_use_defaults_until_the_admin_changes_them(): void
    {
        $this->assertSame(5, Setting::get('hearts_max'));

        Setting::set('hearts_max', 7);

        $this->assertSame(7, Setting::get('hearts_max'));
        $this->assertSame(['placement_test' => true, 'shop' => true, 'leagues' => false, 'share_card' => true, 'seasonal_theme' => false], Setting::get('features'));
    }

    public function test_a_plus_grant_sets_the_learner_expiry_date(): void
    {
        $user = User::factory()->create();
        $expires = now()->addYear()->startOfSecond();

        PlusGrant::create([
            'user_id' => $user->id, 'plan' => 'yearly', 'payment_method' => 'evc',
            'starts_at' => now(), 'expires_at' => $expires,
        ]);

        $this->assertTrue($user->fresh()->hasPlus());
        $this->assertEquals($expires, $user->fresh()->plus_expires_at);
    }

    public function test_point_boost_multiplier_only_during_the_event(): void
    {
        $this->assertSame(1, PointBoost::currentMultiplier());

        PointBoost::create(['title' => 'Ramadan', 'multiplier' => 2, 'starts_at' => now()->subHour(), 'ends_at' => now()->addHour()]);
        PointBoost::create(['title' => 'Old', 'multiplier' => 3, 'starts_at' => now()->subWeek(), 'ends_at' => now()->subDay()]);

        $this->assertSame(2, PointBoost::currentMultiplier());
    }

    public function test_database_seeder_runs(): void
    {
        $this->seed(DatabaseSeeder::class);

        $this->assertDatabaseCount('shop_items', 3);
        $this->assertDatabaseHas('badges', ['key' => 'streak_7']);
    }
}
