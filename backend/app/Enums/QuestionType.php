<?php

namespace App\Enums;

enum QuestionType: string
{
    case MultipleChoice = 'multiple_choice';
    case Matching = 'matching';
    case Typing = 'typing';
    case Listening = 'listening';
    case SentenceBuilding = 'sentence_building';
}
