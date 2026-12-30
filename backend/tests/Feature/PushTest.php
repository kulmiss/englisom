<?php

namespace Tests\Feature;

use App\Models\Announcement;
use App\Models\PlusGrant;
use App\Models\UiText;
use App\Models\User;
use App\Services\PushService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class PushTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        // A throwaway key, only for this test.
        $key = openssl_pkey_new(['private_key_bits' => 2048, 'private_key_type' => OPENSSL_KEYTYPE_RSA]);
        openssl_pkey_export($key, $privateKey);
        $path = tempnam(sys_get_temp_dir(), 'fcm');
        file_put_contents($path, json_encode(['project_id' => 'englisom-test', 'client_email' => 'push@test', 'private_key' => $privateKey]));
        config(['services.firebase.credentials' => $path]);

        Http::fake([
            'oauth2.googleapis.com/token' => Http::response(['access_token' => 'token']),
            'fcm.googleapis.com/*' => Http::response(['name' => 'ok']),
        ]);

        $this->travelTo(now()->setTimezone('Africa/Mogadishu')->setTime(12, 0)->utc());
    }

    private function learner(): User
    {
        $user = User::factory()->create();
        $user->devices()->create(['fcm_token' => 'phone-'.$user->id]);

        return $user->fresh();
    }

    public function test_at_most_two_pushes_a_day(): void
    {
        $user = $this->learner();
        $push = app(PushService::class);

        $this->assertTrue($push->sendToUser($user, 'A', 'a'));
        $this->assertTrue($push->sendToUser($user, 'B', 'b'));
        $this->assertFalse($push->sendToUser($user, 'C', 'c'));

        Http::assertSentCount(3); // 1 token + 2 pushes
    }

    public function test_no_pushes_at_night(): void
    {
        $user = $this->learner();
        $this->travelTo(now()->setTimezone('Africa/Mogadishu')->setTime(23, 30)->utc());

        $this->assertFalse(app(PushService::class)->sendToUser($user, 'A', 'a'));
        Http::assertNothingSent();
    }

    public function test_announcements_are_sent_once(): void
    {
        $this->travelTo(now('Africa/Mogadishu')->setTime(12, 0)->utc());
        $this->learner();
        $this->learner();
        Announcement::create(['title_so' => 'Ciid wanaagsan', 'body_so' => 'Dhibco labanlaab!']);

        $this->artisan('englisom:send-announcements')->assertSuccessful();
        $this->artisan('englisom:send-announcements')->assertSuccessful();

        Http::assertSent(fn ($request) => str_contains($request->url(), 'englisom-test/messages:send') && $request['message']['notification']['title'] === 'Ciid wanaagsan');
        $this->assertSame(2, Announcement::first()->sent_count);
        $this->assertSame(2, collect(Http::recorded())->filter(fn ($r) => str_contains($r[0]->url(), 'messages:send'))->count());
    }

    public function test_announcements_wait_for_the_morning_in_somalia(): void
    {
        $this->travelTo(now('Africa/Mogadishu')->setTime(23, 0)->utc());
        $this->learner();
        $announcement = Announcement::create(['title_so' => 'Habeen', 'body_so' => 'Habeen wanaagsan']);

        $this->artisan('englisom:send-announcements')->assertSuccessful();
        $this->assertNull($announcement->fresh()->sent_at);

        $this->travelTo(now('Africa/Mogadishu')->addDay()->setTime(8, 0)->utc());
        $this->artisan('englisom:send-announcements')->assertSuccessful();
        $this->assertNotNull($announcement->fresh()->sent_at);
    }

    public function test_announcements_are_not_marked_sent_without_firebase(): void
    {
        $path = config('services.firebase.credentials');
        config(['services.firebase.credentials' => null]);
        $this->learner();
        $announcement = Announcement::create(['title_so' => 'War', 'body_so' => 'War cusub']);

        $this->artisan('englisom:send-announcements')->assertSuccessful();
        $this->assertNull($announcement->fresh()->sent_at);

        // Set up too late: old news is not sent any more.
        config(['services.firebase.credentials' => $path]);
        $this->travel(3)->days();
        $this->artisan('englisom:send-announcements')->assertSuccessful();
        $this->assertNull($announcement->fresh()->sent_at);
        Http::assertNothingSent();
    }

    public function test_plus_reminder_three_days_before_the_end(): void
    {
        $soon = $this->learner();
        $later = $this->learner();
        PlusGrant::create(['user_id' => $soon->id, 'plan' => 'monthly', 'starts_at' => now()->subMonth(), 'expires_at' => now()->addDays(2)]);
        PlusGrant::create(['user_id' => $later->id, 'plan' => 'monthly', 'starts_at' => now(), 'expires_at' => now()->addDays(20)]);

        $this->artisan('englisom:plus-reminders')->assertSuccessful();

        $this->assertTrue(PlusGrant::where('user_id', $soon->id)->first()->expiry_reminder_sent);
        $this->assertFalse(PlusGrant::where('user_id', $later->id)->first()->expiry_reminder_sent);
    }

    public function test_one_failed_plus_reminder_does_not_stop_the_others(): void
    {
        $broken = $this->learner();
        $blocked = $this->learner();
        $blocked->forceFill(['is_blocked' => true])->save();
        $fine = $this->learner();
        foreach ([$broken, $blocked, $fine] as $user) {
            PlusGrant::create(['user_id' => $user->id, 'plan' => 'monthly', 'starts_at' => now()->subMonth(), 'expires_at' => now()->addDays(2)]);
        }
        Http::fake([
            'oauth2.googleapis.com/token' => Http::response(['access_token' => 'token']),
            'fcm.googleapis.com/*' => function ($request) use ($broken) {
                if ($request['message']['token'] === 'phone-'.$broken->id) {
                    throw new ConnectionException('Firebase is down');
                }

                return Http::response(['name' => 'ok']);
            },
        ]);

        $this->artisan('englisom:plus-reminders')->assertSuccessful();

        $this->assertTrue(PlusGrant::where('user_id', $fine->id)->first()->expiry_reminder_sent);
        $this->assertFalse(PlusGrant::where('user_id', $broken->id)->first()->expiry_reminder_sent);
        // A blocked learner gets no reminder.
        $this->assertFalse(PlusGrant::where('user_id', $blocked->id)->first()->expiry_reminder_sent);
    }

    public function test_weekly_push_counts_the_same_7_days_as_the_app(): void
    {
        $user = $this->learner();
        $today = now($user->timezone ?: config('app.timezone'));
        $user->dailyActivity()->create(['date' => $today->toDateString(), 'points' => 10, 'lessons_completed' => 1]);
        $user->dailyActivity()->create(['date' => $today->copy()->subDays(6)->toDateString(), 'points' => 5, 'lessons_completed' => 1]);
        $user->dailyActivity()->create(['date' => $today->copy()->subDays(7)->toDateString(), 'points' => 100, 'lessons_completed' => 1]);
        UiText::create(['key' => 'push.weekly.body', 'value_so' => ':points']);

        $this->artisan('englisom:weekly-summary')->assertSuccessful();

        Http::assertSent(fn ($request) => str_contains($request->url(), 'messages:send') && $request['message']['notification']['body'] === '15');
        $this->getJson('/api/v1/stats/weekly', ['Authorization' => 'Bearer '.$user->createToken('t')->plainTextToken])->assertJsonPath('total_points', 15);
    }

    public function test_without_firebase_credentials_nothing_is_sent(): void
    {
        config(['services.firebase.credentials' => null]);

        $this->assertFalse(app(PushService::class)->sendToUser($this->learner(), 'A', 'a'));
        Http::assertNothingSent();
    }
}
