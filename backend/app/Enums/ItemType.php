<?php

namespace App\Enums;

use Filament\Support\Contracts\HasLabel;

enum ItemType: string implements HasLabel
{
    case Word = 'word';
    case Phrase = 'phrase';

    public function getLabel(): string
    {
        return ucfirst(str_replace('_', ' ', $this->value));
    }
}
