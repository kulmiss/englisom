<?php

namespace App\Services;

use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;

/**
 * Checks a Google sign-in "ID token" (a signed JWT) that the phone app sends.
 *
 * We check the signature ourselves with Google's public keys (cached), as
 * Google recommends. The old way (the tokeninfo endpoint) is for debugging
 * only and can be slow or rate limited.
 */
class GoogleTokenVerifier
{
    public const CERTS_URL = 'https://www.googleapis.com/oauth2/v1/certs';

    /** Allowed clock difference between our server and Google, in seconds. */
    private const LEEWAY = 60;

    /**
     * @return array{sub: string, email: string, name: ?string}|null The Google account, or null if the token is not valid.
     */
    public function verify(string $idToken): ?array
    {
        $parts = explode('.', $idToken);
        if (count($parts) !== 3) {
            return null;
        }

        $header = json_decode($this->base64UrlDecode($parts[0]), true);
        $data = json_decode($this->base64UrlDecode($parts[1]), true);
        $signature = $this->base64UrlDecode($parts[2]);
        if (! is_array($header) || ! is_array($data) || ($header['alg'] ?? null) !== 'RS256') {
            return null;
        }

        $cert = $this->certs()[$header['kid'] ?? ''] ?? null;
        if (! $cert || openssl_verify($parts[0].'.'.$parts[1], $signature, $cert, OPENSSL_ALGO_SHA256) !== 1) {
            return null;
        }

        $now = time();
        $notExpired = is_numeric($data['exp'] ?? null) && $now <= $data['exp'] + self::LEEWAY;
        $notFuture = ! is_numeric($data['iat'] ?? null) || $now >= $data['iat'] - self::LEEWAY;
        $validIssuer = in_array($data['iss'] ?? null, ['accounts.google.com', 'https://accounts.google.com'], true);
        $ourApp = in_array($data['aud'] ?? null, config('services.google.client_ids'), true);
        $verified = ($data['email_verified'] ?? null) === true || ($data['email_verified'] ?? null) === 'true';

        if (! $notExpired || ! $notFuture || ! $validIssuer || ! $ourApp || ! $verified || empty($data['sub']) || empty($data['email'])) {
            return null;
        }

        return ['sub' => (string) $data['sub'], 'email' => $data['email'], 'name' => $data['name'] ?? null];
    }

    /** Google's public keys: key id => PEM certificate. Cached as long as Google allows. */
    private function certs(): array
    {
        $cached = Cache::get('google:certs');
        if (is_array($cached)) {
            return $cached;
        }

        $response = Http::timeout(10)->get(self::CERTS_URL);
        if (! $response->ok() || ! is_array($response->json())) {
            return [];
        }

        preg_match('/max-age=(\d+)/', (string) $response->header('Cache-Control'), $m);
        Cache::put('google:certs', $response->json(), now()->addSeconds(max(60, (int) ($m[1] ?? 3600))));

        return $response->json();
    }

    private function base64UrlDecode(string $value): string
    {
        return (string) base64_decode(strtr($value, '-_', '+/').str_repeat('=', (4 - strlen($value) % 4) % 4));
    }
}
