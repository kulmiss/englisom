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
    public function handle(PushService $push): int
    {
        // Most learners are in Somalia. At night there, wait: announcements sent at
        // night would be skipped for them (no pushes at night) and never sent again.
        $hour = (int) now('Africa/Mogadishu')->format('G');
        if ($hour >= PushService::NIGHT_STARTS || $hour < PushService::NIGHT_ENDS) {
            return self::SUCCESS;
        }

        $due = Announcement::whereNull('sent_at')
            ->where(fn ($q) => $q->whereNull('send_at')->orWhere('send_at', '<=', now()))
            ->get();

        foreach ($due as $announcement) {
            // Mark first, so a slow run is never sent twice.
            $announcement->update(['sent_at' => now()]);

            User::where('is_blocked', false)->whereHas('devices')->with('devices')
                ->chunkById(200, function ($users) use ($push, $announcement) {
                    foreach ($users as $user) {
                        // One failed phone (or a Firebase error) must not stop the others.
                        try {
                            $push->sendToUser($user, $announcement->title_so, $announcement->body_so, ['type' => 'announcement']);
                        } catch (Throwable $e) {
                            report($e);
                        }
                    }
                });

            $this->info("Sent: {$announcement->title_so}");
        }

        return self::SUCCESS;
    }
}
