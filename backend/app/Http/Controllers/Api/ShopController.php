<?php

namespace App\Http\Controllers\Api;

use App\Enums\PointReason;
use App\Http\Controllers\Controller;
use App\Http\Resources\UserResource;
use App\Models\Purchase;
use App\Models\ShopItem;
use App\Models\User;
use App\Services\Hearts;
use App\Services\Streak;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class ShopController extends Controller
{
    /** The most streak freezes a learner can hold. */
    public const MAX_FREEZES = 2;

    /**
     * Buy something with points. The app sends its own purchase_id, so a request
     * that is sent twice (slow network, double tap) buys only once.
     */
    public function buy(Request $request, string $key): JsonResponse
    {
        $data = $request->validate(['purchase_id' => ['nullable', 'uuid']]);
        $purchaseId = $data['purchase_id'] ?? null;
        $item = ShopItem::where('key', $key)->where('is_active', true)->firstOrFail();

        DB::transaction(function () use ($request, $item, $purchaseId) {
            $user = User::lockForUpdate()->findOrFail($request->user()->id);

            if ($purchaseId && Purchase::where('user_id', $user->id)->where('client_id', $purchaseId)->exists()) {
                return; // already bought
            }

            abort_if($user->points < $item->price_points, 422, 'not_enough_points');

            match ($item->key) {
                'streak_freeze' => $this->freeze($user),
                'streak_repair' => $this->repair($user),
                'hearts_refill' => $this->refill($user),
                default => abort(422, 'unknown_item'),
            };

            $user->points -= $item->price_points;
            $user->save();
            $user->pointEvents()->create(['amount' => -$item->price_points, 'reason' => PointReason::Purchase]);
            Purchase::create(['user_id' => $user->id, 'shop_item_id' => $item->id, 'points_spent' => $item->price_points, 'client_id' => $purchaseId]);
        });

        return response()->json(['user' => new UserResource($request->user()->refresh())]);
    }

    private function freeze(User $user): void
    {
        abort_if($user->streak_freezes >= self::MAX_FREEZES, 422, 'max_freezes');
        // A freeze covers days still to come. Bought after the streak was
        // already lost, it must not bring that streak back (repair does that).
        if ($user->streak_days > 0 && Streak::current($user) === 0) {
            $user->streak_days = 0;
        }
        $user->streak_freezes++;
    }

    private function repair(User $user): void
    {
        abort_unless(Streak::canRepair($user), 422, 'cannot_repair');
        Streak::repair($user);
    }

    private function refill(User $user): void
    {
        abort_if($user->hasPlus() || Hearts::current($user) >= Hearts::max(), 422, 'hearts_full');
        Hearts::change($user, Hearts::max());
    }
}
