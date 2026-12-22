<?php

namespace App\Enums;

enum AttemptKind: string
{
    case Lesson = 'lesson';
    case Review = 'review';
    case UnitTest = 'unit_test';
}
