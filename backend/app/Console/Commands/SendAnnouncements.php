<?php

namespace App\Console\Commands;

use App\Models\Announcement;
use App\Models\User;
use App\Services\PushService;
use Illuminate\Console\Attributes\Description;
use Illuminate\Console\Attributes\Signature;
use Illuminate\Console\Command;
use Throwable;

#[Signature('englisom:send-announcements')]
#[Description('Send push announcements that are due')]
class SendAnnouncements extends Command
{
    /** An announcement that could not be sent for this long is never sent. */
    public const MAX_AGE_DAYS = 2;

    public function handle(PushService $push): int
    {
        // Most learners are in Somalia. At night there, wait: announcements sent at
        // night would be skipped for them (no pushes at night) and never sent again.
        $hour = (int) now('Africa/Mogadishu')->format('G');
        if ($hour >= PushService::NIGHT_STARTS || $hour < PushService::NIGHT_ENDS) {
            return self::SUCCESS;
        }

        // Without Firebase nothing can be sent: keep them as "not sent yet".
        if (! $push->isReady()) {
            return self::SUCCESS;
        }

        // Older ones are out of date (for example written before Firebase was set up).
        $oldest = now()->subDays(self::MAX_AGE_DAYS);
        $due = Announcement::whereNull('sent_at')
            ->where(fn ($q) => $q->whereNull('send_at')->orWhere('send_at', '<=', now()))
            ->where(fn ($q) => $q->where('send_at', '>=', $oldest)->orWhere(fn ($q) => $q->whereNull('send_at')->where('created_at', '>=', $oldest)))
            ->get();

        foreach ($due as $announcement) {
            // Mark first, so a slow run is never sent twice.
            $announcement->update(['sent_at' => now()]);

            $sent = 0;
            User::where('is_blocked', false)->whereHas('devices')->with('devices')
                ->chunkById(200, function ($users) use ($push, $announcement, &$sent) {
                    foreach ($users as $user) {
                        // One failed phone (or a Firebase error) must not stop the others.
                        try {
                            $sent += $push->sendToUser($user, $announcement->title_so, $announcement->body_so, ['type' => 'announcement']) ? 1 : 0;
                        } catch (Throwable $e) {
                            report($e);
                        }
                    }
                });

            $announcement->update(['sent_count' => $sent]);
            $this->info("Sent to {$sent} learners: {$announcement->title_so}");
        }

        return self::SUCCESS;
    }
}
