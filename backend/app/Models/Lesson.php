<?php

namespace App\Models;

use App\Enums\ContentStatus;
use App\Models\Concerns\HasPublishStatus;
use App\Models\Concerns\HidesWhenDeleted;
use App\Models\Concerns\LogsAdminActivity;
use App\Models\Concerns\SortsLast;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

#[Fillable(['unit_id', 'title', 'title_so', 'question_count', 'sort_order', 'status', 'is_premium'])]
class Lesson extends Model
{
    use HasFactory, HasPublishStatus, HidesWhenDeleted, LogsAdminActivity, SortsLast;

    protected function contentInside(): array
    {
        return ['items', 'questions'];
    }

    protected function casts(): array
    {
        return [
            'status' => ContentStatus::class,
            'is_premium' => 'boolean',
            'first_published_at' => 'datetime',
            'plus_since' => 'datetime',
        ];
    }

    public function unit(): BelongsTo
    {
        return $this->belongsTo(Unit::class);
    }

    public function items(): HasMany
    {
        return $this->hasMany(Item::class)->orderBy('sort_order');
    }

    public function questions(): HasMany
    {
        return $this->hasMany(Question::class)->orderBy('sort_order');
    }

    /**
     * Lessons with something to learn: a published word or question. An empty
     * lesson on the path could never be played, and every lesson after it
     * would stay locked.
     */
    public function scopeWithContent(Builder $query): Builder
    {
        return $query->where(fn (Builder $q) => $q
            ->whereHas('items', fn (Builder $i) => $i->published())
            ->orWhereHas('questions', fn (Builder $i) => $i->published()));
    }

    /** Lessons a free learner can play: a free word, or a question not about a Plus-only word. */
    public function scopeWithFreeContent(Builder $query): Builder
    {
        return $query->where(fn (Builder $q) => $q
            ->whereHas('items', fn (Builder $i) => $i->published()->where('is_premium', false))
            ->orWhereHas('questions', fn (Builder $i) => $i->published()
                ->where(fn (Builder $w) => $w->whereNull('item_id')->orWhereHas('item', fn (Builder $x) => $x->where('is_premium', false)))));
    }

    /** @return array<string, mixed> */
    protected function sortGroup(): array
    {
        return ['unit_id' => $this->unit_id];
    }
}
