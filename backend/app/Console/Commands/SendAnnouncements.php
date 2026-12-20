<?php

namespace App\Console\Commands;

use App\Models\Announcement;
use App\Models\User;
use App\Services\PushService;
use Illuminate\Console\Attributes\Description;
use Illuminate\Console\Attributes\Signature;
use Illuminate\Console\Command;

#[Signature('englisom:send-announcements')]
#[Description('Send push announcements that are due')]
class SendAnnouncements extends Command
{
    public function handle(PushService $push): int
    {
        $due = Announcement::whereNull('sent_at')
            ->where(fn ($q) => $q->whereNull('send_at')->orWhere('send_at', '<=', now()))
            ->get();

        foreach ($due as $announcement) {
            // Mark first, so a slow run is never sent twice.
            $announcement->update(['sent_at' => now()]);

            User::where('is_blocked', false)->whereHas('devices')->with('devices')
                ->chunkById(200, function ($users) use ($push, $announcement) {
                    foreach ($users as $user) {
                        $push->sendToUser($user, $announcement->title_so, $announcement->body_so, ['type' => 'announcement']);
                    }
                });

            $this->info("Sent: {$announcement->title_so}");
        }

        return self::SUCCESS;
    }
}
