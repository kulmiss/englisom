<?php

namespace App\Console\Commands;

use App\Models\PlusGrant;
use App\Models\UiText;
use App\Services\PushService;
use Illuminate\Console\Attributes\Description;
use Illuminate\Console\Attributes\Signature;
use Illuminate\Console\Command;
use Throwable;

#[Signature('englisom:plus-reminders')]
#[Description('Remind learners 3 days before EngliSom Plus ends')]
class SendPlusReminders extends Command
{
    public function handle(PushService $push): int
    {
        $grants = PlusGrant::with('user.devices')
            ->where('expiry_reminder_sent', false)
            ->whereBetween('expires_at', [now(), now()->addDays(3)])
            ->get()
            // Only the grant that really ends the learner's Plus.
            ->filter(fn (PlusGrant $g) => $g->user && ! $g->user->is_blocked && $g->user->plus_expires_at?->equalTo($g->expires_at));

        $title = UiText::forServer('push.plus_expiring.title');
        $body = UiText::forServer('push.plus_expiring.body');

        foreach ($grants as $grant) {
            // One failed phone (or a Firebase error) must not stop the others.
            try {
                if ($push->sendToUser($grant->user, $title, $body, ['type' => 'plus_expiring'])) {
                    $grant->update(['expiry_reminder_sent' => true]);
                }
            } catch (Throwable $e) {
                report($e);
            }
        }

        return self::SUCCESS;
    }
}
