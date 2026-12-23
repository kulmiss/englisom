<?php

namespace App\Models;

use Database\Factories\UserFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Hidden;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Illuminate\Support\Carbon;
use Laravel\Sanctum\HasApiTokens;
use Spatie\Activitylog\LogOptions;
use Spatie\Activitylog\Traits\LogsActivity;

/**
 * A learner who uses the phone app. Admins are in a separate table.
 */
#[Fillable([
    'name', 'email', 'password', 'google_id', 'avatar', 'learning_reason', 'daily_goal',
    'reminder_time', 'timezone', 'placement_level_id',
])]
#[Hidden(['password', 'remember_token', 'google_id'])]
class User extends Authenticatable
{
    /** @use HasFactory<UserFactory> */
    use HasApiTokens, HasFactory, LogsActivity, Notifiable;

    protected function casts(): array
    {
        return [
            'email_verified_at' => 'datetime',
            'password' => 'hashed',
            'last_streak_date' => 'date',
            'hearts_updated_at' => 'datetime',
            'plus_expires_at' => 'datetime',
            'last_active_at' => 'datetime',
            'is_blocked' => 'boolean',
        ];
    }

    /** Only log changes the admin cares about, not every point earned. */
    public function getActivitylogOptions(): LogOptions
    {
        return LogOptions::defaults()
            ->logOnly(['name', 'is_blocked', 'plus_expires_at'])
            ->logOnlyDirty()
            ->dontSubmitEmptyLogs();
    }

    public function hasPlus(): bool
    {
        return $this->plus_expires_at !== null && $this->plus_expires_at->isFuture();
    }

    /** Did the learner have Plus at that time? (It may have ended while the phone was offline.) */
    public function hadPlusAt(Carbon $at): bool
    {
        return $this->plus_expires_at !== null && $this->plus_expires_at->gte($at);
    }

    public function placementLevel(): BelongsTo
    {
        return $this->belongsTo(Level::class, 'placement_level_id');
    }

    public function lessonProgress(): HasMany
    {
        return $this->hasMany(LessonProgress::class);
    }

    public function unitProgress(): HasMany
    {
        return $this->hasMany(UnitProgress::class);
    }

    public function itemProgress(): HasMany
    {
        return $this->hasMany(ItemProgress::class);
    }

    public function pointEvents(): HasMany
    {
        return $this->hasMany(PointEvent::class);
    }

    public function dailyActivity(): HasMany
    {
        return $this->hasMany(DailyActivity::class);
    }

    public function badges(): BelongsToMany
    {
        return $this->belongsToMany(Badge::class, 'user_badges')->withPivot('earned_at');
    }

    public function devices(): HasMany
    {
        return $this->hasMany(Device::class);
    }

    public function plusGrants(): HasMany
    {
        return $this->hasMany(PlusGrant::class);
    }

    public function purchases(): HasMany
    {
        return $this->hasMany(Purchase::class);
    }
}
