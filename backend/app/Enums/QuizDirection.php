<?php

namespace App\Enums;

use Filament\Support\Contracts\HasLabel;

enum QuizDirection: string implements HasLabel
{
    case EnglishToSomali = 'en_so';
    case SomaliToEnglish = 'so_en';

    public function getLabel(): string
    {
        return $this === self::EnglishToSomali ? 'English → Somali' : 'Somali → English';
    }
}
