<?php

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\ConfigController;
use App\Http\Controllers\Api\CourseController;
use App\Http\Controllers\Api\ItemController;
use App\Http\Controllers\Api\ProfileController;
use App\Http\Controllers\Api\ProgressController;
use App\Http\Controllers\Api\ShopController;
use App\Http\Controllers\Api\StatsController;
use App\Http\Middleware\EnsureAppIsAvailable;
use Illuminate\Support\Facades\Route;

/*
 * EngliSom API for the phone app. All addresses start with /api/v1.
 */
Route::prefix('v1')->middleware('throttle:api')->group(function () {
    // No sign in needed.
    Route::get('config', [ConfigController::class, 'show']);
    Route::post('auth/google', [AuthController::class, 'google'])->middleware('throttle:auth');
    Route::get('trial-lesson', [CourseController::class, 'trial'])->middleware(EnsureAppIsAvailable::class);

    // Signed in learners.
    Route::middleware(['auth:sanctum', EnsureAppIsAvailable::class])->group(function () {
        Route::post('auth/logout', [AuthController::class, 'logout']);

        Route::get('me', [ProfileController::class, 'show']);
        Route::patch('me', [ProfileController::class, 'update']);
        Route::post('me/deletion-request', [ProfileController::class, 'requestDeletion']);
        Route::post('devices', [ProfileController::class, 'registerDevice']);

        Route::get('course', [CourseController::class, 'index']);
        Route::get('units/{unit}/pack', [CourseController::class, 'unit']);

        Route::post('items/{item}/report', [ItemController::class, 'report']);
        Route::put('items/{item}/favorite', [ItemController::class, 'favorite']);
        Route::get('favorites', [ItemController::class, 'favorites']);

        Route::post('sync', [ProgressController::class, 'sync']);
        Route::get('progress', [ProgressController::class, 'show']);
        Route::get('review', [ProgressController::class, 'review']);

        Route::post('shop/{key}/buy', [ShopController::class, 'buy']);
        Route::get('badges', [StatsController::class, 'badges']);
        Route::get('stats/weekly', [StatsController::class, 'weekly']);
    });
});
