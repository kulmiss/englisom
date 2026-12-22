<?php

namespace Database\Seeders;

use App\Enums\ContentStatus;
use App\Models\Level;
use Illuminate\Database\Seeder;
use RuntimeException;

/**
 * Full A1 content: units, lessons, words/phrases and unit test questions.
 * The data lives in CSV files in database/seeders/content/a1, so it is easy
 * to read and fix. Everything is saved as draft: check the Somali in the
 * admin panel, then publish. Audio and pictures are added later.
 * Safe to run more than once: rows that already exist are not duplicated.
 */
class A1ContentSeeder extends Seeder
{
    private const DIR = __DIR__.'/content/a1';

    public function run(): void
    {
        $level = Level::firstOrCreate(['code' => 'A1'], [
            'title' => 'Beginner',
            'title_so' => 'Bilow',
            'sort_order' => 1,
            'status' => ContentStatus::Published,
        ]);

        $units = [];
        foreach ($this->readCsv('units.csv') as $row) {
            $units[$row['unit']] = $level->units()->firstOrCreate(['title' => $row['title']], [
                'title_so' => $row['title_so'],
                'description_so' => $row['description_so'],
                'grammar_tip_so' => $row['grammar_tip_so'],
                'sort_order' => (int) $row['unit'],
                'pass_mark' => 80,
                'status' => ContentStatus::Draft,
            ]);
        }

        $lessons = [];
        $order = [];
        foreach ($this->readCsv('items.csv') as $row) {
            $key = $row['unit'].'-'.$row['lesson'];
            $lessons[$key] ??= $units[$row['unit']]->lessons()->firstOrCreate(['title' => $row['lesson_title']], [
                'title_so' => $row['lesson_title_so'],
                'sort_order' => (int) $row['lesson'],
                'status' => ContentStatus::Draft,
            ]);
            $order[$key] = ($order[$key] ?? 0) + 1;

            $lessons[$key]->items()->firstOrCreate(['english' => $row['english']], [
                'type' => $row['type'],
                'somali' => $row['somali'],
                'pronunciation_so' => $row['pronunciation_so'],
                'example_en' => $row['example_en'],
                'example_so' => $row['example_so'],
                'sort_order' => $order[$key],
                'status' => ContentStatus::Draft,
            ]);
        }

        $qOrder = [];
        foreach ($this->readCsv('questions.csv') as $row) {
            $unit = $units[$row['unit']];
            $qOrder[$row['unit']] = ($qOrder[$row['unit']] ?? 0) + 1;

            $unit->questions()->firstOrCreate(['prompt' => $row['prompt']], [
                'type' => $row['type'],
                'direction' => $row['direction'],
                'options' => $row['options'] === '' ? null : explode('|', $row['options']),
                'answer' => explode('|', $row['answer']),
                'explanation_so' => $row['explanation_so'] ?: null,
                'sort_order' => $qOrder[$row['unit']],
                'status' => ContentStatus::Draft,
            ]);
        }
    }

    /** @return list<array<string, string>> */
    private function readCsv(string $file): array
    {
        $handle = fopen(self::DIR.'/'.$file, 'r') ?: throw new RuntimeException("Cannot open {$file}");
        $header = fgetcsv($handle, escape: '');
        $rows = [];
        while (($line = fgetcsv($handle, escape: '')) !== false) {
            if ($line === [null]) {
                continue; // empty line
            }
            $rows[] = array_combine($header, $line);
        }
        fclose($handle);

        return $rows;
    }
}
