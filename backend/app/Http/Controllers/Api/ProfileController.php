<?php

namespace App\Http\Controllers\Api;

use App\Enums\ContentStatus;
use App\Http\Controllers\Controller;
use App\Http\Resources\UserResource;
use App\Models\DeletionRequest;
use App\Models\Device;
use App\Models\Level;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;
use Illuminate\Validation\Rule;

class ProfileController extends Controller
{
    public function show(Request $request): UserResource
    {
        return new UserResource($request->user());
    }

    /** A learner can change their time zone once a week (a quick change could add a streak day). */
    public const TIMEZONE_CHANGE_DAYS = 7;

    /** Onboarding answers and profile changes. */
    public function update(Request $request): UserResource
    {
        // The app sends the avatar as a number.
        if (is_int($request->input('avatar'))) {
            $request->merge(['avatar' => (string) $request->input('avatar')]);
        }

        $data = $request->validate([
            'name' => ['sometimes', 'string', 'min:2', 'max:50'],
            'avatar' => ['sometimes', 'nullable', 'string', 'max:50'],
            'learning_reason' => ['sometimes', 'nullable', 'string', 'max:50'],
            'daily_goal' => ['sometimes', 'integer', 'min:1', 'max:500'],
            'reminder_time' => ['sometimes', 'nullable', 'date_format:H:i'],
            'timezone' => ['sometimes', 'timezone:all_with_bc'],
            'placement_level_id' => ['sometimes', 'nullable', Rule::exists(Level::class, 'id')->where('status', ContentStatus::Published->value)],
        ]);

        $user = $request->user();
        if (isset($data['timezone']) && $data['timezone'] !== $user->timezone) {
            // Ignored (not refused) when changed too often, so the rest still saves.
            $key = 'timezone-changed:'.$user->id;
            if (Cache::has($key)) {
                unset($data['timezone']);
            } else {
                Cache::put($key, true, now()->addDays(self::TIMEZONE_CHANGE_DAYS));
            }
        }

        $user->update($data);

        return new UserResource($request->user()->fresh());
    }

    /** The learner asks to delete their account. The admin approves it. */
    public function requestDeletion(Request $request): JsonResponse
    {
        $data = $request->validate(['reason' => ['nullable', 'string', 'max:1000']]);
        $user = $request->user();

        DeletionRequest::firstOrCreate(
            ['user_id' => $user->id, 'status' => 'pending'],
            ['email' => $user->email, 'reason' => $data['reason'] ?? null],
        );

        return response()->json(['message' => 'ok'], 202);
    }

    /** Save the phone's push token (Firebase). */
    public function registerDevice(Request $request): JsonResponse
    {
        $data = $request->validate([
            'fcm_token' => ['required', 'string', 'max:255'],
            'app_version' => ['nullable', 'string', 'max:20'],
        ]);

        Device::updateOrCreate(
            ['fcm_token' => $data['fcm_token']],
            ['user_id' => $request->user()->id, 'app_version' => $data['app_version'] ?? null, 'last_seen_at' => now()],
        );

        return response()->json(['message' => 'ok']);
    }
}
