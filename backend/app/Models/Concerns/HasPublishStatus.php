<?php

namespace App\Models\Concerns;

use App\Enums\ContentStatus;
use Illuminate\Database\Eloquent\Builder;

/**
 * Content goes from draft to published. The app only sees published content.
 */
trait HasPublishStatus
{
    public function scopePublished(Builder $query): Builder
    {
        return $query->where($this->getTable().'.status', ContentStatus::Published);
    }

    public function isPublished(): bool
    {
        return $this->status === ContentStatus::Published;
    }
}
