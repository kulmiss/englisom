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
    /** "Report error" button on a word. */
    public function report(Request $request, Item $item): JsonResponse
    {
        $data = $request->validate(['message' => ['nullable', 'string', 'max:1000']]);

        ErrorReport::create(['user_id' => $request->user()->id, 'item_id' => $item->id, 'message' => $data['message'] ?? null]);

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
