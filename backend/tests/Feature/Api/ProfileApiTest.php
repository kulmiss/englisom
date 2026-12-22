<?php

namespace Tests\Feature\Api;

use App\Models\Item;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class ProfileApiTest extends TestCase
{
    use RefreshDatabase;

    private User $user;

    protected function setUp(): void
    {
        parent::setUp();
        $this->user = User::factory()->create();
        Sanctum::actingAs($this->user);
    }

    public function test_onboarding_answers_are_saved(): void
    {
        $this->patchJson('/api/v1/me', [
            'name' => 'Hodan', 'avatar' => 'geelo-3', 'learning_reason' => 'work',
            'daily_goal' => 30, 'reminder_time' => '19:30', 'timezone' => 'Africa/Mogadishu',
        ])->assertOk()
            ->assertJsonPath('user.name', 'Hodan')
            ->assertJsonPath('user.reminder_time', '19:30');
    }

    public function test_learners_cannot_change_their_points_or_plus(): void
    {
        $this->patchJson('/api/v1/me', ['points' => 99999, 'plus_expires_at' => '2099-01-01'])->assertOk();

        $this->assertSame(0, $this->user->fresh()->points);
        $this->assertFalse($this->user->fresh()->hasPlus());
    }

    public function test_deletion_request_goes_to_the_admin_inbox_once(): void
    {
        $this->postJson('/api/v1/me/deletion-request', ['reason' => 'No time'])->assertStatus(202);
        $this->postJson('/api/v1/me/deletion-request')->assertStatus(202);

        $this->assertDatabaseCount('deletion_requests', 1);
    }

    public function test_device_token_is_saved(): void
    {
        $this->postJson('/api/v1/devices', ['fcm_token' => 'token-1', 'app_version' => '1.0.0'])->assertOk();

        $this->assertDatabaseHas('devices', ['user_id' => $this->user->id, 'fcm_token' => 'token-1']);
    }

    public function test_report_and_favorite_a_word(): void
    {
        $item = Item::factory()->create();

        $this->postJson("/api/v1/items/{$item->id}/report", ['message' => 'Spelling'])->assertCreated();
        $this->putJson("/api/v1/items/{$item->id}/favorite", ['favorite' => true])->assertOk();

        $this->assertDatabaseHas('error_reports', ['item_id' => $item->id, 'status' => 'open']);
        $this->getJson('/api/v1/favorites')->assertOk()->assertJsonPath('items.0.id', $item->id);
    }

    public function test_logout_removes_the_token(): void
    {
        $token = $this->user->createToken('phone')->plainTextToken;
        $this->app['auth']->forgetGuards();

        $this->postJson('/api/v1/auth/logout', [], ['Authorization' => "Bearer {$token}"])->assertOk();

        $this->assertSame(0, $this->user->tokens()->count());
    }
}
