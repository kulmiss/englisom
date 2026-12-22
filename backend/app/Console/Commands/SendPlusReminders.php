<?php

namespace App\Console\Commands;

use App\Models\PlusGrant;
use App\Models\UiText;
use App\Services\PushService;
use Illuminate\Console\Attributes\Description;
use Illuminate\Console\Attributes\Signature;
use Illuminate\Console\Command;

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
            ->filter(fn (PlusGrant $g) => $g->user && $g->user->plus_expires_at?->equalTo($g->expires_at));

        $title = UiText::where('key', 'push.plus_expiring.title')->value('value_so') ?? 'EngliSom Plus';
        $body = UiText::where('key', 'push.plus_expiring.body')->value('value_so') ?? 'EngliSom Plus-kaagu wuxuu dhamaanayaa 3 maalmood gudahood.';

        foreach ($grants as $grant) {
            if ($push->sendToUser($grant->user, $title, $body, ['type' => 'plus_expiring'])) {
                $grant->update(['expiry_reminder_sent' => true]);
            }
        }

        return self::SUCCESS;
    }
}
