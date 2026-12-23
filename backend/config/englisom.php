<?php

/**
 * Default app settings. The admin can change each one on the Settings page;
 * the saved value (in the "settings" table) wins over the default here.
 */
return [
    'settings' => [
        // Hearts ("wadnaha")
        'hearts_max' => 5,
        'heart_refill_minutes' => 30,

        // Lessons and tests
        'lesson_question_count' => 10,
        'unit_test_pass_mark' => 80,

        // Points
        'points_per_lesson' => 10,
        'points_per_correct_answer' => 1,
        'points_streak_bonus' => 5,
        'retry_points_percent' => 50,
        'review_points_percent' => 50,
        'streak_milestones' => [3, 7, 14, 30, 50, 100, 365],

        // EngliSom Plus prices (USD)
        'plus_price_monthly' => 3.00,
        'plus_price_yearly' => 25.00,
        'plus_features' => ['unlimited_hearts', 'premium_content'],

        // App control
        'min_app_version' => '1.0.0',
        'maintenance_mode' => false,
        'whatsapp_number' => '',
        'support_email' => '',
        'features' => [
            'placement_test' => true,
            'shop' => true,
            'leagues' => false,
            'share_card' => true,
            'seasonal_theme' => false,
        ],
    ],
];
