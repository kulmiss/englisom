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
    public function index(Request $request): JsonResponse
    {
        return response()->json(['levels' => $this->pack->course($request->user()->hasPlus())]);
    }

    /** Download one unit for offline use. Free learners get no Plus-only lessons and words. */
    public function unit(Request $request, Unit $unit): JsonResponse
    {
        abort_unless($unit->isPublished() && $unit->level->isPublished(), 404);
        abort_if($unit->is_premium && ! $request->user()->hasPlus(), 403, 'plus_required');

        return response()->json($this->pack->unit($unit, $request->user()->hasPlus()));
    }

    /**
     * The one lesson a learner can try before signing in:
     * the first free lesson of the course.
     */
    public function trial(): JsonResponse
    {
        $lesson = Lesson::published()->withFreeContent()->where('lessons.is_premium', false)
            ->join('units', 'units.id', '=', 'lessons.unit_id')
            ->join('levels', 'levels.id', '=', 'units.level_id')
            ->where('units.status', ContentStatus::Published)->where('units.is_premium', false)
            ->whereNull('units.deleted_at')
            ->where('levels.status', ContentStatus::Published)
            ->orderBy('levels.sort_order')->orderBy('units.sort_order')->orderBy('lessons.sort_order')->orderBy('lessons.id')
            ->select('lessons.*')
            ->first();

        abort_if($lesson === null, 404);

        // As a free learner: no Plus-only words.
        $unit = collect($this->pack->unit($lesson->unit, plus: false)['lessons'])->firstWhere('id', $lesson->id);

        return response()->json(['unit_id' => $lesson->unit_id, 'lesson' => $unit]);
    }
}
