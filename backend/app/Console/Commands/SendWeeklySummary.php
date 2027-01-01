<?php

namespace App\Console\Commands;

use App\Models\UiText;
use App\Models\User;
use App\Services\PushService;
use App\Services\Streak;
use Illuminate\Console\Attributes\Description;
use Illuminate\Console\Attributes\Signature;
use Illuminate\Console\Command;
use Throwable;

#[Signature('englisom:weekly-summary')]
#[Description('Send each active learner their weekly progress as a push')]
class SendWeeklySummary extends Command
{
    public function handle(PushService $push): int
    {
        $title = UiText::forServer('push.weekly.title');
        $template = UiText::forServer('push.weekly.body');

        User::where('is_blocked', false)->whereHas('devices')
            ->whereHas('dailyActivity', fn ($q) => $q->where('date', '>=', now()->subDays(7)->toDateString())->where('points', '>', 0))
            ->with('devices')
            ->chunkById(200, function ($users) use ($push, $title, $template) {
                foreach ($users as $user) {
                    // The same 7 days as the week in the app (today and the 6 days before).
                    $since = Streak::today($user)->subDays(6)->toDateString();
                    $points = (int) $user->dailyActivity()->where('date', '>=', $since)->sum('points');
                    if ($points === 0) {
                        continue; // "0 points this week" is no good news.
                    }
                    // One failed phone (or a Firebase error) must not stop the others.
                    try {
                        $push->sendToUser($user, $title, str_replace(':points', (string) $points, $template), ['type' => 'weekly_summary']);
                    } catch (Throwable $e) {
                        report($e);
                    }
                }
            });

        return self::SUCCESS;
    }
}
