<?php

namespace App\Models;

use App\Enums\ContentStatus;
use App\Models\Concerns\HasPublishStatus;
use App\Models\Concerns\LogsAdminActivity;
use App\Models\Concerns\SortsLast;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

#[Fillable(['code', 'title', 'title_so', 'description_so', 'sort_order', 'status'])]
class Level extends Model
{
    use HasFactory, HasPublishStatus, LogsAdminActivity, SortsLast;

    protected function casts(): array
    {
        return ['status' => ContentStatus::class, 'first_published_at' => 'datetime'];
    }

    public function units(): HasMany
    {
        return $this->hasMany(Unit::class)->orderBy('sort_order');
    }
}
