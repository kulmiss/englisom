<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\ErrorReport;
use App\Models\Item;
use App\Models\ItemProgress;
use App\Services\ContentPack;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class ItemController extends Controller
{
    /** The most reports kept from one learner per day (the rest are ignored). */
    public const MAX_REPORTS_PER_DAY = 20;

    /**
     * "Report error" button on a word. One open report per learner and word.
     * Over the limit the answer is still "ok": an error would keep the report
     * waiting on the phone and block other saved work.
     */
    public function report(Request $request, Item $item): JsonResponse
    {
        $data = $request->validate(['message' => ['nullable', 'string', 'max:1000']]);

        abort_unless($item->isPublished(), 404);

        $mine = ErrorReport::where('user_id', $request->user()->id);
        $open = (clone $mine)->where('item_id', $item->id)->where('status', 'open')->first();

        if ($open) {
            $open->update(['message' => $data['message'] ?? $open->message]);
        } elseif ((clone $mine)->where('created_at', '>=', now()->subDay())->count() < self::MAX_REPORTS_PER_DAY) {
            ErrorReport::create(['user_id' => $request->user()->id, 'item_id' => $item->id, 'message' => $data['message'] ?? null]);
        }

        return response()->json(['message' => 'ok'], 201);
    }

    /** Add or remove a favorite word. */
    public function favorite(Request $request, Item $item): JsonResponse
    {
        $data = $request->validate(['favorite' => ['required', 'boolean']]);
        // Only words the learner can see: published, and Plus-only words need Plus.
        abort_unless($item->isPublished() && (! $item->is_premium || $request->user()->hasPlus()), 404);

        ItemProgress::updateOrCreate(
            ['user_id' => $request->user()->id, 'item_id' => $item->id],
            ['is_favorite' => $data['favorite']],
        );

        return response()->json(['favorite' => $data['favorite']]);
    }

    public function favorites(Request $request, ContentPack $pack): JsonResponse
    {
        $items = Item::published()
            ->whereIn('id', $request->user()->itemProgress()->where('is_favorite', true)->select('item_id'))
            ->when(! $request->user()->hasPlus(), fn ($q) => $q->where('is_premium', false))
            ->get();

        return response()->json(['items' => $items->map(fn (Item $item) => $pack->item($item))->values()]);
    }
}
