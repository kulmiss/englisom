<?php

use Illuminate\Support\Facades\Schedule;

/*
 * Scheduled jobs. On the live server one cPanel cron job runs
 * "php artisan schedule:run" every minute, and Laravel runs these.
 */

// Run waiting background jobs (CSV import/export). Shared hosting has no
// always-on worker, so we start one every minute and stop when the queue is empty.
Schedule::command('queue:work --stop-when-empty --max-time=50 --tries=3')
    ->everyMinute()
    ->withoutOverlapping();
