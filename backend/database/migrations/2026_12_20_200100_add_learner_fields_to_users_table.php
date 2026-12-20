<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Learners sign in with Google only, so the password can be empty.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->string('password')->nullable()->change();
            $table->string('google_id')->nullable()->unique()->after('email');
            $table->string('avatar', 50)->nullable()->after('name');

            // Onboarding choices.
            $table->string('learning_reason', 50)->nullable();
            $table->unsignedSmallInteger('daily_goal')->default(20);
            $table->time('reminder_time')->nullable();
            $table->string('timezone', 64)->default('Africa/Mogadishu');
            $table->foreignId('placement_level_id')->nullable()->constrained('levels')->nullOnDelete();

            // Points, streak and hearts ("wadnaha").
            $table->unsignedInteger('points')->default(0);
            $table->unsignedInteger('streak_days')->default(0);
            $table->unsignedInteger('longest_streak')->default(0);
            $table->date('last_streak_date')->nullable();
            $table->unsignedSmallInteger('streak_freezes')->default(0);
            $table->unsignedSmallInteger('hearts')->default(5);
            $table->timestamp('hearts_updated_at')->nullable();

            // EngliSom Plus and account state.
            $table->timestamp('plus_expires_at')->nullable();
            $table->boolean('is_blocked')->default(false);
            $table->timestamp('last_active_at')->nullable();
        });
    }

    public function down(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->dropConstrainedForeignId('placement_level_id');
            $table->dropUnique(['google_id']);
            $table->dropColumn([
                'google_id', 'avatar', 'learning_reason', 'daily_goal', 'reminder_time', 'timezone',
                'points', 'streak_days', 'longest_streak', 'last_streak_date', 'streak_freezes',
                'hearts', 'hearts_updated_at', 'plus_expires_at', 'is_blocked', 'last_active_at',
            ]);
        });
    }
};
