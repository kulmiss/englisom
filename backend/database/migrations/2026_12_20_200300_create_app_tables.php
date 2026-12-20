<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

/**
 * Tables the admin manages: settings, inbox, badges, shop, Plus,
 * push devices, app texts and double-points events.
 */
return new class extends Migration
{
    public function up(): void
    {
        // The one admin. Separate from learners, with email + password.
        Schema::create('admins', function (Blueprint $table) {
            $table->id();
            $table->string('name');
            $table->string('email')->unique();
            $table->string('password');
            $table->rememberToken();
            $table->timestamps();
        });

        // All app settings (prices, hearts, minimum app version, switches...).
        Schema::create('settings', function (Blueprint $table) {
            $table->id();
            $table->string('key')->unique();
            $table->json('value')->nullable();
            $table->timestamps();
        });

        // App UI texts in Somali, editable by the admin.
        Schema::create('ui_texts', function (Blueprint $table) {
            $table->id();
            $table->string('key')->unique();
            $table->text('value_so');
            $table->string('note')->nullable();
            $table->timestamps();
        });

        // "Report error" on a word.
        Schema::create('error_reports', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->nullable()->constrained()->nullOnDelete();
            $table->foreignId('item_id')->nullable()->constrained()->nullOnDelete();
            $table->text('message')->nullable();
            $table->string('status', 20)->default('open');
            $table->timestamps();
        });

        // The learner asks; the admin approves and the account is deleted.
        Schema::create('deletion_requests', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->nullable()->constrained()->nullOnDelete();
            $table->string('email');
            $table->text('reason')->nullable();
            $table->string('status', 20)->default('pending');
            $table->timestamp('handled_at')->nullable();
            $table->timestamps();
        });

        Schema::create('badges', function (Blueprint $table) {
            $table->id();
            $table->string('key')->unique();
            $table->string('title_so');
            $table->string('description_so')->nullable();
            $table->string('icon_path')->nullable();
            $table->string('rule', 30);
            $table->unsignedInteger('threshold')->default(1);
            $table->unsignedInteger('sort_order')->default(0);
            $table->boolean('is_active')->default(true);
            $table->timestamps();
        });

        Schema::create('user_badges', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('badge_id')->constrained()->cascadeOnDelete();
            $table->timestamp('earned_at')->useCurrent();
            $table->unique(['user_id', 'badge_id']);
        });

        // Things bought with points (streak freeze, streak repair, hearts refill).
        Schema::create('shop_items', function (Blueprint $table) {
            $table->id();
            $table->string('key')->unique();
            $table->string('title_so');
            $table->string('description_so')->nullable();
            $table->string('icon_path')->nullable();
            $table->unsignedInteger('price_points');
            $table->unsignedInteger('sort_order')->default(0);
            $table->boolean('is_active')->default(true);
            $table->timestamps();
        });

        Schema::create('purchases', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('shop_item_id')->constrained()->cascadeOnDelete();
            $table->unsignedInteger('points_spent');
            $table->timestamps();
        });

        // Manual Plus payments (EVC Plus or Zaad), granted by the admin.
        Schema::create('plus_grants', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('plan', 20);
            $table->string('payment_method', 20)->nullable();
            $table->string('payment_reference')->nullable();
            $table->decimal('amount', 8, 2)->nullable();
            $table->timestamp('starts_at');
            $table->timestamp('expires_at');
            $table->text('note')->nullable();
            $table->boolean('expiry_reminder_sent')->default(false);
            $table->timestamps();
        });

        // Phones that get push notifications (Firebase).
        Schema::create('devices', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('fcm_token', 255)->unique();
            $table->string('app_version', 20)->nullable();
            $table->timestamp('last_seen_at')->nullable();
            $table->timestamps();
        });

        // Push announcements sent from the admin panel.
        Schema::create('announcements', function (Blueprint $table) {
            $table->id();
            $table->string('title_so');
            $table->text('body_so');
            $table->timestamp('send_at')->nullable();
            $table->timestamp('sent_at')->nullable();
            $table->timestamps();
        });

        // Double-points events (Ramadan, Eid...).
        Schema::create('point_boosts', function (Blueprint $table) {
            $table->id();
            $table->string('title');
            $table->unsignedTinyInteger('multiplier')->default(2);
            $table->timestamp('starts_at');
            $table->timestamp('ends_at');
            $table->timestamps();
        });
    }

    public function down(): void
    {
        foreach ([
            'point_boosts', 'announcements', 'devices', 'plus_grants', 'purchases', 'shop_items',
            'user_badges', 'badges', 'deletion_requests', 'error_reports', 'ui_texts', 'settings', 'admins',
        ] as $table) {
            Schema::dropIfExists($table);
        }
    }
};
