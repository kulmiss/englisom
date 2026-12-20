<?php

namespace App\Enums;

enum LessonStatus: string
{
    case InProgress = 'in_progress';
    case Completed = 'completed';
}
