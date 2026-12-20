<?php

namespace App\Providers;

use Filament\Actions\Exports\Models\Export;
use Filament\Actions\Imports\Models\Import;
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
    }
}
