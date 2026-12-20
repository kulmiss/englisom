<?php

namespace App\Models;

use App\Models\Concerns\LogsAdminActivity;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;

/**
 * rule: streak_days, lessons_completed, points or words_learned.
 * The learner earns the badge when the rule reaches "threshold".
 */
#[Fillable(['key', 'title_so', 'description_so', 'icon_path', 'rule', 'threshold', 'sort_order', 'is_active'])]
class Badge extends Model
{
    use LogsAdminActivity;

    protected function casts(): array
    {
        return ['is_active' => 'boolean'];
    }

    public function users(): BelongsToMany
    {
        return $this->belongsToMany(User::class, 'user_badges')->withPivot('earned_at');
    }
}
