<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * Learners must not lose anything when the admin changes content:
 * - deleted content is only hidden (deleted_at), so progress stays and it can be restored
 * - first_published_at / plus_since tell if a phone could have had this content,
 *   so results made offline are still accepted after it was unpublished or made Plus-only
 */
return new class extends Migration
{
    public function up(): void
    {
        foreach (['levels', 'units', 'lessons', 'items'] as $name) {
            Schema::table($name, function (Blueprint $table) use ($name) {
                $table->timestamp('first_published_at')->nullable();
                if ($name !== 'levels') {
                    $table->timestamp('plus_since')->nullable();
                }
            });
            DB::table($name)->where('status', 'published')->update(['first_published_at' => DB::raw('created_at')]);
        }

        foreach (['units', 'lessons', 'items', 'questions'] as $name) {
            Schema::table($name, fn (Blueprint $table) => $table->softDeletes());
        }

        // How many learners got the announcement.
        Schema::table('announcements', fn (Blueprint $table) => $table->unsignedInteger('sent_count')->nullable());

        // The app's own id for a purchase, so a repeated request does not buy twice.
        Schema::table('purchases', function (Blueprint $table) {
            $table->uuid('client_id')->nullable();
            $table->unique(['user_id', 'client_id']);
        });
    }

    public function down(): void
    {
        Schema::table('purchases', function (Blueprint $table) {
            // MySQL needs an index for the user_id foreign key.
            $table->index('user_id');
            $table->dropUnique(['user_id', 'client_id']);
            $table->dropColumn('client_id');
        });
        Schema::table('announcements', fn (Blueprint $table) => $table->dropColumn('sent_count'));

        foreach (['questions', 'items', 'lessons', 'units'] as $name) {
            // Content that was deleted must not come back.
            DB::table($name)->whereNotNull('deleted_at')->delete();
            Schema::table($name, fn (Blueprint $table) => $table->dropSoftDeletes());
        }
        foreach (['levels', 'units', 'lessons', 'items'] as $name) {
            Schema::table($name, fn (Blueprint $table) => $table->dropColumn($name === 'levels' ? ['first_published_at'] : ['first_published_at', 'plus_since']));
        }
    }
};
