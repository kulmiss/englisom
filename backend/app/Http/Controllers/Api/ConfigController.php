<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\PointBoost;
use App\Models\Setting;
use App\Models\ShopItem;
use App\Models\UiText;
use Illuminate\Http\JsonResponse;

class ConfigController extends Controller
{
    /**
     * App settings. The app asks for this at start, before sign in.
     */
    public function show(): JsonResponse
    {
        $s = Setting::allValues();

        return response()->json([
            'min_app_version' => $s['min_app_version'],
            'maintenance_mode' => (bool) $s['maintenance_mode'],
            'whatsapp_number' => (string) $s['whatsapp_number'],
            'features' => $s['features'],
            'hearts_max' => (int) $s['hearts_max'],
            'heart_refill_minutes' => (int) $s['heart_refill_minutes'],
            'lesson_question_count' => (int) $s['lesson_question_count'],
            'streak_milestones' => $s['streak_milestones'],
            'plus' => [
                'price_monthly' => (float) $s['plus_price_monthly'],
                'price_yearly' => (float) $s['plus_price_yearly'],
                'features' => $s['plus_features'],
            ],
            // How the server counts points, so the app shows the same numbers.
            'points' => [
                'per_lesson' => (int) $s['points_per_lesson'],
                'per_correct_answer' => (int) $s['points_per_correct_answer'],
                'retry_percent' => (int) $s['retry_points_percent'],
                'review_percent' => (int) $s['review_points_percent'],
            ],
            'points_multiplier' => PointBoost::currentMultiplier(),
            // The phone stops the extra points at this time, also offline.
            'points_multiplier_ends_at' => PointBoost::current()?->ends_at->toIso8601String(),
            'shop' => ShopItem::where('is_active', true)->orderBy('sort_order')
                ->get(['id', 'key', 'title_so', 'description_so', 'price_points']),
            'texts' => UiText::pluck('value_so', 'key'),
        ]);
    }
}
