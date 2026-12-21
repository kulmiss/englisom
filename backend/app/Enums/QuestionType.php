<?php

namespace App\Enums;

use Filament\Support\Contracts\HasLabel;

enum QuestionType: string implements HasLabel
{
    case MultipleChoice = 'multiple_choice';
    case Matching = 'matching';
    case Typing = 'typing';
    case Listening = 'listening';
    case SentenceBuilding = 'sentence_building';

    public function getLabel(): string
    {
        return ucfirst(str_replace('_', ' ', $this->value));
    }
}
