<?php

namespace App\Models;

use App\Models\Concerns\LogsAdminActivity;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\Cache;

/**
 * App settings as key/value pairs. Use Setting::get('hearts_max').
 */
#[Fillable(['key', 'value'])]
class Setting extends Model
{
    use LogsAdminActivity;

    private const CACHE_KEY = 'englisom.settings';

    protected function casts(): array
    {
        return ['value' => 'json'];
    }

    /** All settings: defaults from config/englisom.php, then saved values. */
    public static function allValues(): array
    {
        $saved = Cache::rememberForever(self::CACHE_KEY, fn () => static::query()->pluck('value', 'key')->all());

        return array_replace(config('englisom.settings'), $saved);
    }

    public static function get(string $key, mixed $default = null): mixed
    {
        return static::allValues()[$key] ?? $default;
    }

    public static function set(string $key, mixed $value): void
    {
        static::updateOrCreate(['key' => $key], ['value' => $value]);
        Cache::forget(self::CACHE_KEY);
    }

    public static function setMany(array $values): void
    {
        foreach ($values as $key => $value) {
            static::updateOrCreate(['key' => $key], ['value' => $value]);
        }
        Cache::forget(self::CACHE_KEY);
    }
}
