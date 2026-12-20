<?php

namespace App\Enums;

enum PointReason: string
{
    case Lesson = 'lesson';
    case CorrectAnswer = 'correct_answer';
    case StreakBonus = 'streak_bonus';
    case Review = 'review';
    case UnitTest = 'unit_test';
    case Purchase = 'purchase';
    case AdminAdjust = 'admin_adjust';
}
