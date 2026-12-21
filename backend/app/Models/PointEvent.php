<?php

namespace App\Models;

use App\Enums\PointReason;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\MorphTo;

#[Fillable(['user_id', 'amount', 'reason', 'source_type', 'source_id', 'created_at'])]
class PointEvent extends Model
{
    public const UPDATED_AT = null;

    protected function casts(): array
    {
        return ['reason' => PointReason::class];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function source(): MorphTo
    {
        return $this->morphTo();
    }
}
