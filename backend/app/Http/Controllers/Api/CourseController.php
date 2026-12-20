<?php

namespace App\Http\Controllers\Api;

use App\Enums\ContentStatus;
use App\Http\Controllers\Controller;
use App\Models\Lesson;
use App\Models\Unit;
use App\Services\ContentPack;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class CourseController extends Controller
{
    public function __construct(private ContentPack $pack) {}

    /** The course map (levels, units, lessons). */
    public function index(): JsonResponse
    {
        return response()->json(['levels' => $this->pack->course()]);
    }

    /** Download one unit for offline use. */
    public function unit(Request $request, Unit $unit): JsonResponse
    {
        abort_unless($unit->isPublished() && $unit->level->isPublished(), 404);
        abort_if($unit->is_premium && ! $request->user()->hasPlus(), 403, 'plus_required');

        $pack = $this->pack->unit($unit);

        // Free learners do not get Plus-only lessons and words.
        if (! $request->user()->hasPlus()) {
            $pack['lessons'] = collect($pack['lessons'])
                ->reject(fn ($lesson) => $lesson['is_premium'])
                ->map(fn ($lesson) => [...$lesson, 'items' => collect($lesson['items'])->reject(fn ($i) => $i['is_premium'])->values()])
                ->values();
        }

        return response()->json($pack);
    }

    /**
     * The one lesson a learner can try before signing in:
     * the first free lesson of the course.
     */
    public function trial(): JsonResponse
    {
        $lesson = Lesson::published()->where('lessons.is_premium', false)
            ->join('units', 'units.id', '=', 'lessons.unit_id')
            ->join('levels', 'levels.id', '=', 'units.level_id')
            ->where('units.status', ContentStatus::Published)->where('units.is_premium', false)
            ->where('levels.status', ContentStatus::Published)
            ->orderBy('levels.sort_order')->orderBy('units.sort_order')->orderBy('lessons.sort_order')
            ->select('lessons.*')
            ->first();

        abort_if($lesson === null, 404);

        $unit = collect($this->pack->unit($lesson->unit)['lessons'])->firstWhere('id', $lesson->id);

        return response()->json(['unit_id' => $lesson->unit_id, 'lesson' => $unit]);
    }
}
