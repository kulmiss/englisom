<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * What each learner has done. Progress links to content by id,
 * so editing content keeps the learner's progress.
 */
return new class extends Migration
{
    public function up(): void
    {
        // One row per learner per lesson.
        Schema::create('lesson_progress', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('lesson_id')->constrained()->cascadeOnDelete();
            $table->string('status', 20)->default('in_progress');
            $table->unsignedTinyInteger('best_score')->default(0);
            $table->unsignedSmallInteger('attempts')->default(0);
            $table->json('resume_state')->nullable();
            $table->timestamp('completed_at')->nullable();
            $table->timestamps();
            $table->unique(['user_id', 'lesson_id']);
        });

        // Unit skip tests and unit tests.
        Schema::create('unit_progress', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('unit_id')->constrained()->cascadeOnDelete();
            $table->unsignedTinyInteger('best_test_score')->default(0);
            $table->timestamp('test_passed_at')->nullable();
            $table->timestamps();
            $table->unique(['user_id', 'unit_id']);
        });

        // Spaced repetition and favorites, per word.
        Schema::create('item_progress', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('item_id')->constrained()->cascadeOnDelete();
            $table->unsignedTinyInteger('box')->default(0);
            $table->timestamp('due_at')->nullable();
            $table->unsignedInteger('correct_count')->default(0);
            $table->unsignedInteger('wrong_count')->default(0);
            $table->boolean('is_favorite')->default(false);
            $table->timestamp('last_seen_at')->nullable();
            $table->timestamps();
            $table->unique(['user_id', 'item_id']);
            $table->index(['user_id', 'due_at']);
        });

        // Every point a learner earns or spends. Weekly leagues will use this.
        Schema::create('point_events', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->integer('amount');
            $table->string('reason', 30);
            $table->nullableMorphs('source');
            $table->timestamp('created_at')->useCurrent();
            $table->index(['user_id', 'created_at']);
        });

        // One row per learner per day: streak, daily goal and weekly summary.
        Schema::create('daily_activity', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->date('date');
            $table->unsignedInteger('points')->default(0);
            $table->unsignedSmallInteger('lessons_completed')->default(0);
            $table->boolean('used_freeze')->default(false);
            $table->timestamps();
            $table->unique(['user_id', 'date']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('daily_activity');
        Schema::dropIfExists('point_events');
        Schema::dropIfExists('item_progress');
        Schema::dropIfExists('unit_progress');
        Schema::dropIfExists('lesson_progress');
    }
};
