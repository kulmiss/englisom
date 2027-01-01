<?php

namespace App\Models;

use App\Models\Concerns\LogsAdminActivity;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;

#[Fillable(['key', 'value_so', 'note'])]
class UiText extends Model
{
    use LogsAdminActivity;

    /**
     * Every text that can be changed, with its normal Somali text.
     * The list is made from the app by tools/app_texts.py.
     *
     * @return array<string, string>
     */
    public static function defaults(): array
    {
        static $texts;

        return $texts ??= json_decode(file_get_contents(resource_path('app-texts.json')), true);
    }

    /** The admin's text for a push message, or the normal one. */
    public static function forServer(string $key): string
    {
        return static::where('key', $key)->value('value_so') ?? static::defaults()[$key];
    }
}
