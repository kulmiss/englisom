<?php

namespace App\Models;

use App\Models\Concerns\LogsAdminActivity;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;

/**
 * key: streak_freeze, streak_repair or hearts_refill.
 */
#[Fillable(['key', 'title_so', 'description_so', 'icon_path', 'price_points', 'sort_order', 'is_active'])]
class ShopItem extends Model
{
    use LogsAdminActivity;

    protected function casts(): array
    {
        return ['is_active' => 'boolean'];
    }
}
