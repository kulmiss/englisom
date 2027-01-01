<?php

namespace App\Services;

use App\Models\Item;
use App\Models\Lesson;
use App\Models\Level;
use App\Models\Question;
use App\Models\Setting;
use App\Models\Unit;
use Illuminate\Support\Facades\Storage;

/**
 * Builds the JSON the app saves for offline use.
 * Only published content is sent.
 */
class ContentPack
{
    /**
     * The course map: levels > units > lessons, without the words.
     * $plus changes pack_version, so the app downloads the unit packs again
     * when the learner gets (or loses) Plus.
     */
    public function course(bool $plus = false): array
    {
        $levels = Level::published()->orderBy('sort_order')->orderBy('id')->with([
            // A unit with nothing to learn yet would be an empty stop on the map.
            'units' => fn ($q) => $q->published()->whereHas('lessons', fn ($l) => $l->published()->withContent())->orderBy('sort_order')->orderBy('id'),
            'units.lessons' => fn ($q) => $q->published()->withContent()->orderBy('sort_order')->orderBy('id')->withCount(['items' => fn ($q) => $q->published()])
                ->when(! $plus, fn ($q) => $q->withExists([
                    'items as has_free_items' => fn ($q) => $q->published()->where('is_premium', false),
                    'questions as has_free_questions' => fn ($q) => $q->published()
                        ->where(fn ($q) => $q->whereNull('item_id')->orWhereHas('item', fn ($i) => $i->where('is_premium', false))),
                ])),
        ])->get();

        return $levels->map(fn (Level $level) => [
            'id' => $level->id,
            'code' => $level->code,
            'title' => $level->title,
            'title_so' => $level->title_so,
            'description_so' => $level->description_so,
            'units' => $level->units->map(fn (Unit $unit) => [
                'id' => $unit->id,
                'title' => $unit->title,
                'title_so' => $unit->title_so,
                'description_so' => $unit->description_so,
                'image_url' => $this->url($unit->image_path),
                'learning_reasons' => $unit->learning_reasons ?? [],
                'is_premium' => $unit->is_premium,
                'pack_version' => $this->unitVersion($unit, $plus),
                'lessons' => $unit->lessons->map(fn (Lesson $lesson) => [
                    'id' => $lesson->id,
                    'title' => $lesson->title,
                    'title_so' => $lesson->title_so,
                    // Only Plus-only words: a free learner gets nothing to play,
                    // so the app must show "Plus" (not "not downloaded", which
                    // would also lock every lesson after it).
                    'is_premium' => $lesson->is_premium || (! $plus && ! $lesson->has_free_items && ! $lesson->has_free_questions),
                    'word_count' => $lesson->items_count,
                ])->values(),
            ])->values(),
        ])->values()->all();
    }

    /**
     * Everything the app needs to teach one unit offline.
     * For free learners ($plus false) Plus-only lessons, words and the
     * questions about those words are left out.
     */
    public function unit(Unit $unit, bool $plus = false): array
    {
        $unit->load([
            'level',
            'lessons' => fn ($q) => $q->published()->withContent()->orderBy('sort_order')->orderBy('id'),
            'lessons.items' => fn ($q) => $q->published()->orderBy('sort_order')->orderBy('id'),
            'lessons.questions' => fn ($q) => $q->published()->orderBy('sort_order')->orderBy('id'),
            'questions' => fn ($q) => $q->published()->whereNull('lesson_id')->orderBy('sort_order')->orderBy('id'),
        ]);

        $premiumItemIds = $plus ? [] : Item::whereIn('lesson_id', $unit->lessons->pluck('id'))
            ->where('is_premium', true)->pluck('id')->all();
        $free = fn (Question $q) => ! in_array($q->item_id, $premiumItemIds);

        return [
            'id' => $unit->id,
            'level_id' => $unit->level_id,
            'level_code' => $unit->level->code,
            'title' => $unit->title,
            'title_so' => $unit->title_so,
            'description_so' => $unit->description_so,
            'grammar_tip_so' => $unit->grammar_tip_so,
            'image_url' => $this->url($unit->image_path),
            'is_premium' => $unit->is_premium,
            'pass_mark' => $unit->pass_mark ?? (int) Setting::get('unit_test_pass_mark'),
            'pack_version' => $this->unitVersion($unit, $plus),
            // Free learners get Plus-only lessons without their words, so the
            // app can show them on the path with a "Plus needed" lock.
            'lessons' => $unit->lessons->map(fn (Lesson $lesson) => [
                'id' => $lesson->id,
                'title' => $lesson->title,
                'title_so' => $lesson->title_so,
                // Like the course map: nothing free in it means Plus-only.
                'is_premium' => $lesson->is_premium || (! $plus
                    && $lesson->items->where('is_premium', false)->isEmpty()
                    && $lesson->questions->filter($free)->isEmpty()),
                'question_count' => $lesson->question_count ?? (int) Setting::get('lesson_question_count'),
                'items' => $lesson->is_premium && ! $plus ? [] : $lesson->items->filter(fn (Item $item) => $plus || ! $item->is_premium)
                    ->map(fn (Item $item) => $this->item($item))->values(),
                'questions' => $lesson->is_premium && ! $plus ? [] : $lesson->questions->filter($free)->map(fn (Question $q) => $this->question($q))->values(),
            ])->values(),
            'unit_test' => $unit->questions->filter($free)->map(fn (Question $q) => $this->question($q))->values(),
        ];
    }

    public function item(Item $item): array
    {
        return [
            'id' => $item->id,
            'type' => $item->type->value,
            'english' => $item->english,
            'somali' => $item->somali,
            'pronunciation_so' => $item->pronunciation_so,
            'example_en' => $item->example_en,
            'example_so' => $item->example_so,
            'audio_url' => $this->url($item->audio_path),
            'audio_slow_url' => $this->url($item->audio_slow_path),
            'example_audio_url' => $this->url($item->example_audio_path),
            'image_url' => $this->url($item->image_path),
            'is_premium' => $item->is_premium,
        ];
    }

    public function question(Question $question): array
    {
        return [
            'id' => $question->id,
            'type' => $question->type->value,
            'direction' => $question->direction->value,
            'item_id' => $question->item_id,
            'prompt' => $question->prompt,
            'options' => $question->options ?? [],
            'answer' => $question->answer ?? [],
            'explanation_so' => $question->explanation_so,
            'audio_url' => $this->url($question->audio_path),
        ];
    }

    /**
     * Changes when anything in the unit changes, so the app knows
     * when to download the pack again.
     */
    public function unitVersion(Unit $unit, bool $plus = false): string
    {
        $lessonIds = $unit->lessons()->pluck('id');
        $times = [
            $unit->updated_at?->timestamp,
            $unit->lessons()->max('updated_at'),
            Item::whereIn('lesson_id', $lessonIds)->max('updated_at'),
            Item::whereIn('lesson_id', $lessonIds)->count(),
            Question::where('unit_id', $unit->id)->orWhereIn('lesson_id', $lessonIds)->max('updated_at'),
            Question::where('unit_id', $unit->id)->orWhereIn('lesson_id', $lessonIds)->count(),
            $unit->lessons()->count(),
            $plus ? 'plus' : 'free',
            // The pack holds these defaults from Settings, so a change must
            // reach phones that already have the unit.
            (int) Setting::get('unit_test_pass_mark'),
            (int) Setting::get('lesson_question_count'),
        ];

        return substr(sha1(implode('|', $times)), 0, 12);
    }

    private function url(?string $path): ?string
    {
        return $path ? Storage::disk('public')->url($path) : null;
    }
}
