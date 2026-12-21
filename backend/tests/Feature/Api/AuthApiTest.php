<?php

namespace Tests\Feature\Api;

use App\Models\Setting;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Http;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AuthApiTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();
        config(['services.google.client_ids' => ['our-app.apps.googleusercontent.com']]);
    }

    /** A signed Google ID token, made with our own test key. */
    private string $token = '';

    private static ?array $key = null;

    /** Makes a test RSA key and certificate once, like Google's. */
    private function key(): array
    {
        if (static::$key === null) {
            $private = openssl_pkey_new(['private_key_bits' => 2048, 'private_key_type' => OPENSSL_KEYTYPE_RSA]);
            $cert = openssl_csr_sign(openssl_csr_new(['commonName' => 'test'], $private), null, $private, 1);
            openssl_x509_export($cert, $pem);
            static::$key = ['private' => $private, 'cert' => $pem];
        }

        return static::$key;
    }

    private function sign(array $claims, string $kid = 'key-1'): string
    {
        $enc = fn (string $v) => rtrim(strtr(base64_encode($v), '+/', '-_'), '=');
        $unsigned = $enc(json_encode(['alg' => 'RS256', 'kid' => $kid, 'typ' => 'JWT'])).'.'.$enc(json_encode($claims));
        openssl_sign($unsigned, $signature, $this->key()['private'], OPENSSL_ALGO_SHA256);

        return $unsigned.'.'.$enc($signature);
    }

    private function fakeGoogle(array $overrides = []): void
    {
        Http::fake(['www.googleapis.com/oauth2/v1/certs' => Http::response(['key-1' => $this->key()['cert']], 200, ['Cache-Control' => 'public, max-age=3600'])]);
        $this->token = $this->sign([
            'iss' => 'https://accounts.google.com',
            'aud' => 'our-app.apps.googleusercontent.com',
            'sub' => 'google-123',
            'email' => 'amina@example.com',
            'email_verified' => true,
            'name' => 'Amina Ali',
            'iat' => time(),
            'exp' => time() + 3600,
            ...$overrides,
        ]);
    }

    public function test_a_token_with_a_bad_signature_is_refused(): void
    {
        $this->fakeGoogle();
        [$head, $body] = explode('.', $this->token);

        $this->postJson('/api/v1/auth/google', ['id_token' => $head.'.'.$body.'.bad', 'device_name' => 'Pixel'])->assertUnauthorized();
        $this->assertSame(0, User::count());
    }

    public function test_an_expired_token_is_refused(): void
    {
        $this->fakeGoogle(['exp' => time() - 3600]);

        $this->postJson('/api/v1/auth/google', ['id_token' => $this->token, 'device_name' => 'Pixel'])->assertUnauthorized();
    }

    public function test_google_sign_in_creates_a_learner_and_returns_a_token(): void
    {
        $this->fakeGoogle();

        $response = $this->postJson('/api/v1/auth/google', ['id_token' => $this->token, 'device_name' => 'Pixel'])
            ->assertOk()
            ->assertJsonPath('is_new', true)
            ->assertJsonPath('user.name', 'Amina Ali')
            ->assertJsonPath('user.hearts', 5);

        $this->getJson('/api/v1/me', ['Authorization' => 'Bearer '.$response->json('token')])
            ->assertOk()->assertJsonPath('user.email', 'amina@example.com');
    }

    public function test_signing_in_again_finds_the_same_learner(): void
    {
        $this->fakeGoogle();
        $this->postJson('/api/v1/auth/google', ['id_token' => $this->token, 'device_name' => 'Pixel']);
        $this->postJson('/api/v1/auth/google', ['id_token' => $this->token, 'device_name' => 'Tablet'])
            ->assertJsonPath('is_new', false);

        $this->assertSame(1, User::count());
        $this->assertSame(2, User::first()->tokens()->count());
    }

    public function test_a_token_for_another_app_is_refused(): void
    {
        $this->fakeGoogle(['aud' => 'someone-else']);

        $this->postJson('/api/v1/auth/google', ['id_token' => $this->token, 'device_name' => 'Pixel'])->assertUnauthorized();
        $this->assertSame(0, User::count());
    }

    public function test_blocked_learners_are_stopped(): void
    {
        $user = User::factory()->create(['google_id' => 'google-123']);
        $user->forceFill(['is_blocked' => true])->save();
        Sanctum::actingAs($user);

        $this->getJson('/api/v1/me')->assertForbidden()->assertJsonPath('message', 'blocked');
    }

    public function test_maintenance_mode_stops_the_api_but_not_config(): void
    {
        Setting::set('maintenance_mode', true);
        Sanctum::actingAs(User::factory()->create());

        $this->getJson('/api/v1/me')->assertStatus(503);
        $this->getJson('/api/v1/config')->assertOk()->assertJsonPath('maintenance_mode', true);
    }

    public function test_guests_need_a_token(): void
    {
        $this->getJson('/api/v1/me')->assertUnauthorized();
    }
}
