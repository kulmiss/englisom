<?php

namespace App\Services;

use App\Models\Device;
use App\Models\User;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

/**
 * Sends push notifications with Firebase Cloud Messaging (HTTP v1).
 *
 * Rules from DECISIONS.md:
 * - No pushes at night (22:00 to 07:00 in the learner's time zone).
 * - At most 2 pushes per learner per day.
 *
 * Needs FIREBASE_CREDENTIALS in .env: the path to the Firebase service account
 * JSON file. Keep that file outside the git folder. Without it, nothing is sent.
 */
class PushService
{
    public const MAX_PER_DAY = 2;

    /** The Android notification channel (the app makes it with the same id). */
    public const CHANNEL = 'news';

    public const NIGHT_STARTS = 22;

    public const NIGHT_ENDS = 7;

    /** Is the Firebase file on the server? Without it nothing can be sent. */
    public function isReady(): bool
    {
        return $this->credentials() !== null;
    }

    /** Send to one learner. Returns true if at least one phone got it. */
    public function sendToUser(User $user, string $title, string $body, array $data = []): bool
    {
        if (! $this->allowedNow($user)) {
            return false;
        }

        $sent = false;
        foreach ($user->devices as $device) {
            $sent = $this->sendToDevice($device, $title, $body, $data) || $sent;
        }

        if ($sent) {
            $key = $this->counterKey($user);
            Cache::add($key, 0, now()->addDays(2));
            Cache::increment($key);
        }

        return $sent;
    }

    public function allowedNow(User $user): bool
    {
        $hour = (int) now($user->timezone ?: config('app.timezone'))->format('G');
        $night = $hour >= self::NIGHT_STARTS || $hour < self::NIGHT_ENDS;

        return ! $night && (int) Cache::get($this->counterKey($user), 0) < self::MAX_PER_DAY;
    }

    private function counterKey(User $user): string
    {
        return 'push:'.$user->id.':'.now($user->timezone ?: config('app.timezone'))->toDateString();
    }

    private function sendToDevice(Device $device, string $title, string $body, array $data): bool
    {
        $credentials = $this->credentials();
        if (! $credentials) {
            Log::info('Push skipped: FIREBASE_CREDENTIALS is not set.', ['title' => $title]);

            return false;
        }

        $response = Http::withToken($this->accessToken($credentials))
            ->post("https://fcm.googleapis.com/v1/projects/{$credentials['project_id']}/messages:send", [
                'message' => [
                    'token' => $device->fcm_token,
                    'notification' => ['title' => $title, 'body' => $body],
                    'data' => array_map('strval', $data),
                    'android' => ['priority' => 'normal', 'notification' => ['channel_id' => self::CHANNEL]],
                ],
            ]);

        // The app was removed or the token is old: forget this phone.
        if (in_array($response->status(), [404, 400], true) && str_contains($response->body(), 'UNREGISTERED')) {
            $device->delete();

            return false;
        }

        return $response->successful();
    }

    private function credentials(): ?array
    {
        $path = config('services.firebase.credentials');

        if (! $path || ! is_readable($path)) {
            return null;
        }

        return json_decode(file_get_contents($path), true);
    }

    /** Google OAuth token for FCM, made from the service account key. Cached for 50 minutes. */
    private function accessToken(array $credentials): string
    {
        return Cache::remember('fcm:access-token', now()->addMinutes(50), function () use ($credentials) {
            $now = time();
            $encode = fn (array $part) => rtrim(strtr(base64_encode(json_encode($part)), '+/', '-_'), '=');
            $unsigned = $encode(['alg' => 'RS256', 'typ' => 'JWT']).'.'.$encode([
                'iss' => $credentials['client_email'],
                'scope' => 'https://www.googleapis.com/auth/firebase.messaging',
                'aud' => 'https://oauth2.googleapis.com/token',
                'iat' => $now,
                'exp' => $now + 3600,
            ]);
            openssl_sign($unsigned, $signature, $credentials['private_key'], 'sha256WithRSAEncryption');
            $jwt = $unsigned.'.'.rtrim(strtr(base64_encode($signature), '+/', '-_'), '=');

            return Http::asForm()->post('https://oauth2.googleapis.com/token', [
                'grant_type' => 'urn:ietf:params:oauth:grant-type:jwt-bearer',
                'assertion' => $jwt,
            ])->throw()->json('access_token');
        });
    }
}
