<?php

namespace App\Providers;

use Dedoc\Scramble\Scramble;
use Dedoc\Scramble\Support\Generator\OpenApi;
use Dedoc\Scramble\Support\Generator\SecurityScheme;
use Filament\Actions\Exports\Models\Export;
use Filament\Actions\Imports\Models\Import;
use Filament\Support\Facades\FilamentTimezone;
use Illuminate\Cache\RateLimiting\Limit;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Gate;
use Illuminate\Support\Facades\RateLimiter;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        //
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        // CSV imports and exports belong to the admin (not to a learner).
        Import::polymorphicUserRelationship();
        Export::polymorphicUserRelationship();

        // The admin panel shows and asks for times in Somalia time. The database
        // stays in UTC. Without this, "send at 10:00" went out at 13:00 in Somalia.
        FilamentTimezone::set('Africa/Mogadishu');

        // API rate limits: 120 calls a minute per learner.
        // Before sign in we only know the IP address. Somali mobile networks put
        // many people behind one IP (CGNAT), so those limits are much higher.
        RateLimiter::for('api', fn (Request $request) => $request->user()
            ? Limit::perMinute(120)->by('user:'.$request->user()->id)
            : Limit::perMinute(1000)->by('ip:'.$request->ip()));
        // Sign in: each Google token can be tried 10 times a minute.
        RateLimiter::for('auth', fn (Request $request) => [
            Limit::perMinute(600)->by('auth-ip:'.$request->ip()),
            Limit::perMinute(10)->by('auth-token:'.sha1($request->string('id_token'))),
        ]);

        // API docs (made automatically from the code) at /docs/api.
        // Only the signed-in admin can see them on the live server.
        Gate::define('viewApiDocs', fn ($user = null) => auth('admin')->check());
        Scramble::configure()
            ->routes(fn ($route) => str_starts_with($route->uri, 'api/v1'))
            ->withDocumentTransformers(fn (OpenApi $openApi) => $openApi->secure(SecurityScheme::http('bearer')));
    }
}
