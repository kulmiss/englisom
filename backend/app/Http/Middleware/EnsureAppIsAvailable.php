<?php

namespace App\Http\Middleware;

use App\Models\Setting;
use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

/**
 * Stops blocked learners, and everyone while maintenance mode is on.
 */
class EnsureAppIsAvailable
{
    public function handle(Request $request, Closure $next): Response
    {
        if (Setting::get('maintenance_mode')) {
            return response()->json(['message' => 'maintenance'], 503);
        }

        $user = $request->user();

        if ($user?->is_blocked) {
            $user->currentAccessToken()?->delete();

            return response()->json(['message' => 'blocked'], 403);
        }

        if ($user && (! $user->last_active_at || $user->last_active_at->lt(now()->subMinutes(5)))) {
            $user->forceFill(['last_active_at' => now()])->saveQuietly();
        }

        return $next($request);
    }
}
