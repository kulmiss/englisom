<?php

namespace Database\Seeders;

use App\Models\Badge;
use App\Models\ShopItem;
use Illuminate\Database\Seeder;

/**
 * Starting badges and shop items. The admin can edit them later.
 * The Somali text here must be checked.
 */
class AppDataSeeder extends Seeder
{
    public function run(): void
    {
        $shop = [
            ['streak_freeze', 'Barafeynta xariijinta', 200],
            ['streak_repair', 'Dib u soo celi xariijinta', 400],
            ['hearts_refill', 'Buuxi wadnaha', 300],
        ];
        foreach ($shop as $i => [$key, $title, $price]) {
            ShopItem::firstOrCreate(['key' => $key], ['title_so' => $title, 'price_points' => $price, 'sort_order' => $i + 1]);
        }

        $badges = [
            ['first_lesson', 'Casharkii ugu horreeyay', 'lessons_completed', 1],
            ['streak_7', 'Toddobaad xariijin ah', 'streak_days', 7],
            ['streak_30', 'Bil xariijin ah', 'streak_days', 30],
            ['words_100', '100 erey', 'words_learned', 100],
            ['points_1000', '1000 dhibcood', 'points', 1000],
        ];
        foreach ($badges as $i => [$key, $title, $rule, $threshold]) {
            Badge::firstOrCreate(['key' => $key], [
                'title_so' => $title, 'rule' => $rule, 'threshold' => $threshold, 'sort_order' => $i + 1,
            ]);
        }
    }
}
