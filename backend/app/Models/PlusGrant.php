<?php

namespace App\Models;

use App\Models\Concerns\LogsAdminActivity;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

/**
 * One manual Plus payment. Saving a grant updates the learner's plus_expires_at.
 */
#[Fillable([
    'user_id', 'plan', 'payment_method', 'payment_reference', 'amount', 'starts_at', 'expires_at',
    'note', 'expiry_reminder_sent',
])]
class PlusGrant extends Model
{
    use LogsAdminActivity;

    protected function casts(): array
    {
        return [
            'starts_at' => 'datetime',
            'expires_at' => 'datetime',
            'expiry_reminder_sent' => 'boolean',
        ];
    }

    protected static function booted(): void
    {
        $sync = function (PlusGrant $grant) {
            $latest = static::where('user_id', $grant->user_id)->max('expires_at');
            $grant->user->forceFill(['plus_expires_at' => $latest])->save();
        };

        static::saved($sync);
        static::deleted($sync);
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }
}
