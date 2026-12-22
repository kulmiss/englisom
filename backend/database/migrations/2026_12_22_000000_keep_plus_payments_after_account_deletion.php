<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Plus payments are money records: keep them when a learner's account is
 * deleted (the learner link becomes empty instead of deleting the row).
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::table('plus_grants', function (Blueprint $table) {
            $table->dropForeign(['user_id']);
        });
        Schema::table('plus_grants', function (Blueprint $table) {
            $table->foreignId('user_id')->nullable()->change();
            $table->foreign('user_id')->references('id')->on('users')->nullOnDelete();
        });
    }

    public function down(): void
    {
        Schema::table('plus_grants', function (Blueprint $table) {
            $table->dropForeign(['user_id']);
        });
        Schema::table('plus_grants', function (Blueprint $table) {
            $table->foreignId('user_id')->nullable(false)->change();
            $table->foreign('user_id')->references('id')->on('users')->cascadeOnDelete();
        });
    }
};
