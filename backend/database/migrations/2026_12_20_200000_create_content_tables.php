<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Learning content: Level > Unit > Lesson > Item, plus quiz questions.
 */
return new class extends Migration
{
    public function up(): void
    {
        // A1, A2, B1 ...
        Schema::create('levels', function (Blueprint $table) {
            $table->id();
            $table->string('code', 10)->unique();
            $table->string('title');
            $table->string('title_so')->nullable();
            $table->text('description_so')->nullable();
            $table->unsignedInteger('sort_order')->default(0);
            $table->string('status', 20)->default('draft');
            $table->timestamps();
        });

        // A topic inside a level, for example "Greetings".
        Schema::create('units', function (Blueprint $table) {
            $table->id();
            $table->foreignId('level_id')->constrained()->cascadeOnDelete();
            $table->string('title');
            $table->string('title_so')->nullable();
            $table->text('description_so')->nullable();
            $table->text('grammar_tip_so')->nullable();
            $table->json('learning_reasons')->nullable();
            $table->string('image_path')->nullable();
            $table->unsignedTinyInteger('pass_mark')->nullable();
            $table->unsignedInteger('sort_order')->default(0);
            $table->string('status', 20)->default('draft');
            $table->boolean('is_premium')->default(false);
            $table->timestamps();
        });

        Schema::create('lessons', function (Blueprint $table) {
            $table->id();
            $table->foreignId('unit_id')->constrained()->cascadeOnDelete();
            $table->string('title');
            $table->string('title_so')->nullable();
            $table->unsignedSmallInteger('question_count')->nullable();
            $table->unsignedInteger('sort_order')->default(0);
            $table->string('status', 20)->default('draft');
            $table->boolean('is_premium')->default(false);
            $table->timestamps();
        });

        // A word or a phrase.
        Schema::create('items', function (Blueprint $table) {
            $table->id();
            $table->foreignId('lesson_id')->constrained()->cascadeOnDelete();
            $table->string('type', 20)->default('word');
            $table->string('english');
            $table->string('somali');
            $table->string('pronunciation_so')->nullable();
            $table->string('example_en')->nullable();
            $table->string('example_so')->nullable();
            $table->string('audio_path')->nullable();
            $table->string('audio_slow_path')->nullable();
            $table->string('example_audio_path')->nullable();
            $table->string('image_path')->nullable();
            $table->unsignedInteger('sort_order')->default(0);
            $table->string('status', 20)->default('draft');
            $table->boolean('is_premium')->default(false);
            $table->timestamps();
        });

        // Hand-made quiz questions. Simple questions can also be built
        // from items automatically, so lessons do not need these.
        Schema::create('questions', function (Blueprint $table) {
            $table->id();
            $table->foreignId('unit_id')->nullable()->constrained()->cascadeOnDelete();
            $table->foreignId('lesson_id')->nullable()->constrained()->cascadeOnDelete();
            $table->foreignId('item_id')->nullable()->constrained()->nullOnDelete();
            $table->string('type', 30);
            $table->string('direction', 10)->default('en_so');
            $table->text('prompt');
            $table->json('options')->nullable();
            $table->json('answer');
            $table->text('explanation_so')->nullable();
            $table->string('audio_path')->nullable();
            $table->unsignedInteger('sort_order')->default(0);
            $table->string('status', 20)->default('draft');
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('questions');
        Schema::dropIfExists('items');
        Schema::dropIfExists('lessons');
        Schema::dropIfExists('units');
        Schema::dropIfExists('levels');
    }
};
