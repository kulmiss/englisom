<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\UserResource;
use App\Models\User;
use App\Services\GoogleTokenVerifier;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class AuthController extends Controller
{
    /**
     * Sign in with Google. The app sends the Google ID token,
     * and gets back an EngliSom API token.
     */
    public function google(Request $request, GoogleTokenVerifier $google): JsonResponse
    {
        $data = $request->validate([
            'id_token' => ['required', 'string'],
            'device_name' => ['required', 'string', 'max:100'],
        ]);

        $account = $google->verify($data['id_token']);
        abort_if($account === null, 401, 'invalid_google_token');

        $user = User::where('google_id', $account['sub'])->first()
            ?? User::where('email', $account['email'])->first()
            ?? new User;

        $isNew = ! $user->exists;
        $user->fill([
            'google_id' => $account['sub'],
            'email' => $account['email'],
            'name' => $user->name ?: ($account['name'] ?: strstr($account['email'], '@', true)),
        ]);
        $user->email_verified_at ??= now();
        $user->save();
        $user->refresh();

        abort_if($user->is_blocked, 403, 'blocked');

        return response()->json([
            'token' => $user->createToken($data['device_name'])->plainTextToken,
            'is_new' => $isNew,
            'user' => new UserResource($user),
        ]);
    }

    public function logout(Request $request): JsonResponse
    {
        $data = $request->validate(['fcm_token' => ['nullable', 'string', 'max:255']]);

        // No more pushes for this learner on this phone.
        if (! empty($data['fcm_token'])) {
            $request->user()->devices()->where('fcm_token', $data['fcm_token'])->delete();
        }
        $request->user()->currentAccessToken()->delete();

        return response()->json(['message' => 'ok']);
    }
}
