<?php

use Illuminate\Support\Facades\Route;

// The public website. Google Play needs the privacy and account deletion pages.
Route::view('/', 'site.home');
Route::view('/privacy', 'site.privacy');
Route::view('/terms', 'site.terms');
Route::view('/delete-account', 'site.delete-account');
