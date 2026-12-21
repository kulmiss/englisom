<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Resources\UserResource;
use App\Models\Item;
use App\Models\Lesson;
use App\Services\Badges;
use App\Services\ContentPack;
use App\Services\ProgressService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;

class ProgressController extends Controller
{
    /** Where the learner stopped in a lesson is small; refuse anything bigger. */
    public const MAX_RESUME_BYTES = 20000;

    /**
     * Send results made offline (or online). Each result has its own
     * client_id, so sending the same result twice is safe.
     */
    public function sync(Request $request, ProgressService $progress): JsonResponse
    {
        $data = $request->validate([
            'attempts' => ['array', 'max:50'],
            'attempts.*.client_id' => ['required', 'uuid'],
            'attempts.*.kind' => ['required', Rule::in(['lesson', 'review', 'unit_test'])],
            'attempts.*.lesson_id' => ['nullable', 'integer'],
            'attempts.*.unit_id' => ['nullable', 'integer'],
            'attempts.*.finished_at' => ['required', 'date'],
            'attempts.*.answers' => ['required', 'array', 'min:1', 'max:60'],
            'attempts.*.abandoned' => ['sometimes', 'boolean'],
            'attempts.*.answers.*.item_id' => ['nullable', 'integer'],
            'attempts.*.answers.*.correct' => ['required', 'boolean'],
            'resume' => ['array', 'max:50'],
            'resume.*.lesson_id' => ['required', 'integer'],
            'resume.*.state' => ['nullable', 'array', function ($attribute, $value, $fail) {
                if (strlen((string) json_encode($value)) > self::MAX_RESUME_BYTES) {
                    $fail('The resume state is too big.');
                }
            }],
        ]);

        // Check that the words and lessons exist with one query each
        // (not one query per answer, which made big syncs slow).
        $itemIds = collect($data['attempts'] ?? [])->pluck('answers')->flatten(1)->pluck('item_id')->filter()->unique();
        if ($itemIds->diff(Item::whereIn('id', $itemIds)->pluck('id'))->isNotEmpty()) {
            throw ValidationException::withMessages(['attempts' => 'An answer is about a word that does not exist.']);
        }
        $lessonIds = collect($data['resume'] ?? [])->pluck('lesson_id')->unique();
        if ($lessonIds->diff(Lesson::whereIn('id', $lessonIds)->pluck('id'))->isNotEmpty()) {
            throw ValidationException::withMessages(['resume' => 'Unknown lesson.']);
        }

        $user = $request->user();
        $results = [];

        foreach ($data['attempts'] ?? [] as $attempt) {
            $saved = $progress->record($user, $attempt);
            $results[] = [
                'client_id' => $attempt['client_id'],
                'points' => $saved['points'],
                'duplicate' => $saved['duplicate'],
                'unit_test_passed' => $saved['unit_test_passed'],
            ];
        }

        foreach ($data['resume'] ?? [] as $resume) {
            $progress->saveResume($user, $resume['lesson_id'], $resume['state'] ?? null);
        }

        $user->refresh();
        $badges = Badges::check($user);

        return response()->json([
            'results' => $results,
            'new_badges' => $badges->map(fn ($b) => ['id' => $b->id, 'key' => $b->key, 'title_so' => $b->title_so])->values(),
            'user' => new UserResource($user),
        ]);
    }

    /** All progress, so a new phone can continue where the learner stopped. */
    public function show(Request $request): JsonResponse
    {
        $user = $request->user();

        return response()->json([
            'lessons' => $user->lessonProgress()->get(['lesson_id', 'status', 'best_score', 'attempts', 'resume_state', 'completed_at']),
            'units' => $user->unitProgress()->get(['unit_id', 'best_test_score', 'test_passed_at']),
            'words' => $user->itemProgress()->get(['item_id', 'box', 'due_at', 'is_favorite']),
        ]);
    }

    /** Words due for review today (the daily review set). */
    public function review(Request $request, ContentPack $pack): JsonResponse
    {
        $limit = (int) $request->integer('limit', 20);

        $items = Item::published()
            ->join('item_progress', 'item_progress.item_id', '=', 'items.id')
            ->where('item_progress.user_id', $request->user()->id)
            ->where('item_progress.due_at', '<=', now())
            ->when(! $request->user()->hasPlus(), fn ($q) => $q->where('items.is_premium', false))
            ->orderBy('item_progress.due_at')
            ->limit(min(max($limit, 1), 50))
            ->select('items.*')
            ->get();

        return response()->json(['items' => $items->map(fn (Item $item) => $pack->item($item))->values()]);
    }
}
