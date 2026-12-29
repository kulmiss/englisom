<?php

namespace App\Providers\Filament;

use Filament\Http\Middleware\Authenticate;
use Filament\Http\Middleware\AuthenticateSession;
use Filament\Http\Middleware\DisableBladeIconComponents;
use Filament\Http\Middleware\DispatchServingFilamentEvent;
use Filament\Pages\Dashboard;
use Filament\Panel;
use Filament\PanelProvider;
use Filament\Support\Colors\Color;
use Illuminate\Cookie\Middleware\AddQueuedCookiesToResponse;
use Illuminate\Cookie\Middleware\EncryptCookies;
use Illuminate\Foundation\Http\Middleware\PreventRequestForgery;
use Illuminate\Routing\Middleware\SubstituteBindings;
use Illuminate\Session\Middleware\StartSession;
use Illuminate\View\Middleware\ShareErrorsFromSession;

class AdminPanelProvider extends PanelProvider
{
    public function panel(Panel $panel): Panel
    {
        return $panel
            ->default()
            ->id('admin')
            ->path('admin')
            ->authGuard('admin')
            ->login()
            ->databaseNotifications()
            ->brandName('EngliSom')
            ->font('Plus Jakarta Sans')
            // EngliSom colors (see UI-UX-STANDARDS.md)
            ->colors([
                'primary' => [
                    50 => '#F3F8FE', 100 => '#E4EFFD', 200 => '#CADFFB', 300 => '#9CC6F8',
                    400 => '#62AEFF', 500 => '#3E86E4', 600 => '#1B66D1', 700 => '#124A9C',
                    800 => '#113F82', 900 => '#0F2A52', 950 => '#0A1C38',
                ],
                'success' => Color::hex('#0E8A5C'),
                'danger' => Color::hex('#D93A4A'),
                'warning' => Color::hex('#F2B544'),
                'gray' => Color::Slate,
            ])
            ->navigationGroups(['Content', 'Learners', 'Inbox', 'Motivation', 'App'])
            ->discoverResources(in: app_path('Filament/Resources'), for: 'App\Filament\Resources')
            ->discoverPages(in: app_path('Filament/Pages'), for: 'App\Filament\Pages')
            ->pages([
                Dashboard::class,
            ])
            ->discoverWidgets(in: app_path('Filament/Widgets'), for: 'App\Filament\Widgets')
            ->middleware([
                DisableBladeIconComponents::class,
                EncryptCookies::class,
                AddQueuedCookiesToResponse::class,
                StartSession::class,
                ShareErrorsFromSession::class,
                PreventRequestForgery::class,
                AuthenticateSession::class,
                SubstituteBindings::class,
                DispatchServingFilamentEvent::class,
            ])
            ->authMiddleware([
                Authenticate::class,
            ]);
    }
}
