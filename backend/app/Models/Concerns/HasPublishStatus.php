<?php

namespace App\Models\Concerns;

use App\Enums\ContentStatus;
use App\Models\User;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Carbon;

/**
 * Content goes from draft to published. The app only sees published content.
 */
trait HasPublishStatus
{
    /** A phone may still have the free copy this long after content became Plus-only. */
    public const PLUS_GRACE_DAYS = 14;

    /** Remember when content was first published, and when free content became Plus-only. */
    protected static function bootHasPublishStatus(): void
    {
        static::saving(function (Model $content) {
            if (! $content->hasCast('first_published_at')) {
                return;
            }
            if ($content->exists && $content->isDirty('is_premium')) {
                $content->plus_since = $content->is_premium && $content->first_published_at ? now() : null;
            }
            if ($content->isPublished()) {
                $content->first_published_at ??= now();
            }
        });
    }

    public function scopePublished(Builder $query): Builder
    {
        return $query->where($this->getTable().'.status', ContentStatus::Published);
    }

    public function isPublished(): bool
    {
        return $this->status === ContentStatus::Published;
    }

    /**
     * Could this learner's phone have this content at that time? True also for
     * content that was unpublished, deleted or made Plus-only after the phone
     * downloaded it, so results made offline are not lost.
     */
    public function couldBeOnPhone(User $user, Carbon $at): bool
    {
        if (! $this->first_published_at) {
            return false;
        }

        return ! $this->is_premium
            || $user->hadPlusAt($at)
            || ($this->plus_since && $at->lte($this->plus_since->copy()->addDays(self::PLUS_GRACE_DAYS)));
    }
}
