<?php

namespace App\Services;

use Illuminate\Support\Facades\Http;

/**
 * Checks a Google sign-in "ID token" that the phone app sends.
 * Google's tokeninfo endpoint checks the signature and expiry for us.
 */
class GoogleTokenVerifier
{
    /**
     * @return array{sub: string, email: string, name: ?string}|null The Google account, or null if the token is not valid.
     */
    public function verify(string $idToken): ?array
    {
        $response = Http::timeout(10)->get('https://oauth2.googleapis.com/tokeninfo', ['id_token' => $idToken]);

        if (! $response->ok()) {
            return null;
        }

        $data = $response->json();
        $validIssuer = in_array($data['iss'] ?? null, ['accounts.google.com', 'https://accounts.google.com'], true);
        $ourApp = in_array($data['aud'] ?? null, config('services.google.client_ids'), true);
        $verified = ($data['email_verified'] ?? null) === true || ($data['email_verified'] ?? null) === 'true';

        if (! $validIssuer || ! $ourApp || ! $verified || empty($data['sub']) || empty($data['email'])) {
            return null;
        }

        return ['sub' => $data['sub'], 'email' => $data['email'], 'name' => $data['name'] ?? null];
    }
}
