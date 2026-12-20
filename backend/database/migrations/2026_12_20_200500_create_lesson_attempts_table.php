<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Every finished lesson, review or unit test the app sends.
 * client_id stops the same result from counting twice after an offline sync.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('lesson_attempts', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->uuid('client_id');
            $table->string('kind', 20);
            $table->foreignId('lesson_id')->nullable()->constrained()->nullOnDelete();
            $table->foreignId('unit_id')->nullable()->constrained()->nullOnDelete();
            $table->unsignedSmallInteger('correct');
            $table->unsignedSmallInteger('total');
            $table->unsignedTinyInteger('score');
            $table->unsignedInteger('points');
            $table->smallInteger('hearts_change')->default(0);
            $table->timestamp('finished_at');
            $table->timestamps();
            $table->unique(['user_id', 'client_id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('lesson_attempts');
    }
};
