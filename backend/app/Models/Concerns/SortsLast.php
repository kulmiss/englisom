<?php

namespace App\Models\Concerns;

use Illuminate\Database\Eloquent\Model;

/**
 * New content added in the admin panel goes after the content that is
 * already there (the form has no order field, so it used to get 0 and
 * jump to the top: a new lesson became the first lesson of its unit).
 */
trait SortsLast
{
    protected static function bootSortsLast(): void
    {
        static::creating(function (Model $model) {
            if (array_key_exists('sort_order', $model->getAttributes())) {
                return; // set on purpose (import, seeder, test)
            }
            $model->sort_order = (int) static::query()->where($model->sortGroup())->max('sort_order') + 1;
        });

        // Moved to another unit (or lesson): it goes last there too.
        static::updating(function (Model $model) {
            $moved = $model->sortGroup() !== [] && $model->isDirty(array_keys($model->sortGroup()));
            if ($moved && ! $model->isDirty('sort_order')) {
                $model->sort_order = (int) static::query()->where($model->sortGroup())->whereKeyNot($model->getKey())->max('sort_order') + 1;
            }
        });
    }

    /**
     * The column values that make one list (for example the lessons of one unit).
     *
     * @return array<string, mixed>
     */
    protected function sortGroup(): array
    {
        return [];
    }
}
