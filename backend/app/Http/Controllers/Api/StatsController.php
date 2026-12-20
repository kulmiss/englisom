<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Badge;
use App\Services\Streak;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;

class StatsController extends Controller
{
    /** All badges, and which ones the learner has. */
    public function badges(Request $request): JsonResponse
    {
        $earned = $request->user()->badges()->pluck('user_badges.earned_at', 'badges.id');

        $badges = Badge::where('is_active', true)->orderBy('sort_order')->get()
            ->map(fn (Badge $badge) => [
                'id' => $badge->id,
                'key' => $badge->key,
                'title_so' => $badge->title_so,
                'description_so' => $badge->description_so,
                'icon_url' => $badge->icon_path ? Storage::disk('public')->url($badge->icon_path) : null,
                'rule' => $badge->rule,
                'threshold' => $badge->threshold,
                'earned_at' => $earned[$badge->id] ?? null,
            ]);

        return response()->json(['badges' => $badges]);
    }

    /** The weekly summary: the last 7 days. */
    public function weekly(Request $request): JsonResponse
    {
        $user = $request->user();
        $today = Streak::today($user);
        $start = $today->copy()->subDays(6);

        $days = $user->dailyActivity()->where('date', '>=', $start->toDateString())->get()
            ->keyBy(fn ($d) => $d->date->toDateString());

        $week = collect(range(0, 6))->map(function (int $i) use ($start, $days) {
            $date = $start->copy()->addDays($i)->toDateString();

            return [
                'date' => $date,
                'points' => $days[$date]->points ?? 0,
                'lessons' => $days[$date]->lessons_completed ?? 0,
            ];
        });

        return response()->json([
            'days' => $week,
            'total_points' => $week->sum('points'),
            'total_lessons' => $week->sum('lessons'),
            'words_learned' => $user->itemProgress()->where('box', '>=', 2)->count(),
            'streak_days' => Streak::current($user),
        ]);
    }
}
