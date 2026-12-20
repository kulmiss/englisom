#!/bin/sh
# Update the live server to the newest code on GitHub.
# Run on the server:  cd ~/englisom/backend && sh deploy.sh
set -e
cd "$(dirname "$0")"

echo "1/6 Maintenance mode on"
php artisan down --retry=30 || true

echo "2/6 Get the new code"
git pull --ff-only

echo "3/6 Install PHP packages"
composer install --no-dev --optimize-autoloader --no-interaction

echo "4/6 Update the database"
php artisan migrate --force

echo "5/6 Speed up (cache config, routes, views, Filament)"
php artisan optimize
php artisan filament:optimize
php artisan storage:link 2>/dev/null || true

echo "6/6 Maintenance mode off"
php artisan up

echo "Done."
