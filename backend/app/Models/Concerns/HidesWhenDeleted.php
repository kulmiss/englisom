<?php

namespace App\Models\Concerns;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\SoftDeletes;

/**
 * "Delete" only hides the content (and everything inside it), so learners
 * keep their progress and the admin can restore it.
 */
trait HidesWhenDeleted
{
    use SoftDeletes;

    /** @return list<string> relations that are deleted and restored together with this one */
    protected function contentInside(): array
    {
        return [];
    }

    protected static function bootHidesWhenDeleted(): void
    {
        static::deleted(function (Model $content) {
            foreach ($content->contentInside() as $relation) {
                $content->{$relation}()->get()->each->delete();
            }
        });

        // Only what was deleted together with it, not what was deleted before.
        static::restoring(function (Model $content) {
            foreach ($content->contentInside() as $relation) {
                $content->{$relation}()->onlyTrashed()->where('deleted_at', '>=', $content->deleted_at)->get()->each->restore();
            }
        });
    }
}
