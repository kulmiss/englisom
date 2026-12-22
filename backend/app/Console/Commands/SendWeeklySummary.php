<?php

namespace App\Console\Commands;

use App\Models\UiText;
use App\Models\User;
use App\Services\PushService;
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
        $title = UiText::where('key', 'push.weekly.title')->value('value_so') ?? 'Toddobaadkaaga';
        $template = UiText::where('key', 'push.weekly.body')->value('value_so') ?? 'Toddobaadkan waxaad heshay :points dhibcood. Sii wad!';

        User::where('is_blocked', false)->whereHas('devices')
            ->whereHas('dailyActivity', fn ($q) => $q->where('date', '>=', now()->subDays(7)->toDateString()))
            ->with('devices')
            ->chunkById(200, function ($users) use ($push, $title, $template) {
                foreach ($users as $user) {
                    $points = (int) $user->dailyActivity()->where('date', '>=', now()->subDays(7)->toDateString())->sum('points');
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
