#!/bin/sh
# Runs each time the app container starts.
set -e
cd /var/www/html

# The scheduler container only waits for the app container to finish setup.
if [ "$SKIP_SETUP" = "1" ]; then
    until [ -f vendor/autoload.php ] && [ -f .env ]; do sleep 3; done
    exec "$@"
fi

# First start: install PHP packages and make the .env file.
if [ ! -f vendor/autoload.php ]; then
    composer install --no-interaction --prefer-dist
fi
if [ ! -f .env ]; then
    cp .env.example .env
fi
if ! grep -q '^APP_KEY=base64' .env; then
    php artisan key:generate --force
fi

# Wait for MySQL, then create or update the tables.
echo "Waiting for MySQL..."
until php -r 'try { new PDO("mysql:host=" . getenv("DB_HOST") . ";port=3306", getenv("DB_USERNAME"), getenv("DB_PASSWORD")); } catch (Exception $e) { exit(1); }' 2>/dev/null; do
    sleep 2
done
php artisan migrate --force
php artisan storage:link 2>/dev/null || true

# Let Apache write logs, cache and uploads.
chown -R www-data:www-data storage bootstrap/cache

exec "$@"
