<?php

namespace App\Http\Resources;

use App\Models\User;
use App\Services\Hearts;
use App\Services\Streak;
use Illuminate\Http\Request;
use Illuminate\Http\Resources\Json\JsonResource;

/** @mixin User */
class UserResource extends JsonResource
{
    public static $wrap = 'user';

    public function toArray(Request $request): array
    {
        return [
            'id' => $this->id,
            'name' => $this->name,
            'email' => $this->email,
            'avatar' => $this->avatar,
            'learning_reason' => $this->learning_reason,
            'daily_goal' => $this->daily_goal,
            'reminder_time' => $this->reminder_time ? substr($this->reminder_time, 0, 5) : null,
            'timezone' => $this->timezone,
            'placement_level_id' => $this->placement_level_id,
            'points' => $this->points,
            'streak_days' => Streak::current($this->resource),
            'can_repair_streak' => Streak::canRepair($this->resource),
            'longest_streak' => $this->longest_streak,
            'last_streak_date' => $this->last_streak_date?->toDateString(),
            'streak_freezes' => $this->streak_freezes,
            'hearts' => Hearts::current($this->resource),
            'hearts_max' => Hearts::max(),
            'next_heart_at' => Hearts::nextHeartAt($this->resource)?->toIso8601String(),
            'has_plus' => $this->hasPlus(),
            'plus_expires_at' => $this->plus_expires_at?->toIso8601String(),
            'created_at' => $this->created_at?->toIso8601String(),
        ];
    }
}
