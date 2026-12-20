<?php

namespace Database\Seeders;

use App\Enums\ContentStatus;
use App\Enums\ItemType;
use App\Models\Level;
use Illuminate\Database\Seeder;

/**
 * A tiny sample (level A1, one unit, one lesson) so you can see the app
 * working locally. Real content comes from CSV import later.
 * The Somali text here must be checked before it goes live.
 */
class SampleContentSeeder extends Seeder
{
    public function run(): void
    {
        $level = Level::firstOrCreate(['code' => 'A1'], [
            'title' => 'Beginner',
            'title_so' => 'Bilow',
            'sort_order' => 1,
            'status' => ContentStatus::Published,
        ]);

        $unit = $level->units()->firstOrCreate(['title' => 'Greetings'], [
            'title_so' => 'Salaanta',
            'sort_order' => 1,
            'pass_mark' => 80,
            'status' => ContentStatus::Draft,
        ]);

        $lesson = $unit->lessons()->firstOrCreate(['title' => 'Say hello'], [
            'title_so' => 'Salaan',
            'sort_order' => 1,
            'status' => ContentStatus::Draft,
        ]);

        $items = [
            ['Hello', 'Salaan', 'He-loo', 'Hello, Amina!', 'Salaan, Amina!'],
            ['Good morning', 'Subax wanaagsan', 'Gud moor-ning', 'Good morning, Ahmed.', 'Subax wanaagsan, Axmed.'],
            ['Thank you', 'Mahadsanid', 'Taank yuu', 'Thank you, Hodan.', 'Mahadsanid, Hodan.'],
            ['Goodbye', 'Nabad gelyo', 'Gud-baay', 'Goodbye, Omar.', 'Nabad gelyo, Cumar.'],
            ['Yes', 'Haa', 'Yes', 'Yes, please.', 'Haa, fadlan.'],
            ['No', 'Maya', 'Noow', 'No, thank you.', 'Maya, mahadsanid.'],
        ];

        foreach ($items as $i => [$en, $so, $say, $exEn, $exSo]) {
            $lesson->items()->firstOrCreate(['english' => $en], [
                'type' => str_contains($en, ' ') ? ItemType::Phrase : ItemType::Word,
                'somali' => $so,
                'pronunciation_so' => $say,
                'example_en' => $exEn,
                'example_so' => $exSo,
                'sort_order' => $i + 1,
                'status' => ContentStatus::Draft,
            ]);
        }
    }
}
