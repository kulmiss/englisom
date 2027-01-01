#!/bin/sh
# Runs each time the app container starts.
set -e
cd /var/www/html

# Written only after the PHP packages are fully installed and work.
# (vendor/autoload.php is not enough: composer writes it before it is done.)
READY=vendor/.englisom-ready

# The scheduler container only waits for the app container to finish setup.
if [ "$SKIP_SETUP" = "1" ]; then
    until [ -f "$READY" ] && grep -qs '^APP_KEY=base64' .env; do sleep 3; done
    exec "$@"
fi

# Install the PHP packages if they are missing or broken. A broken install
# (for example, stopped halfway) is deleted and done again.
if [ ! -f "$READY" ]; then
    if [ -f vendor/autoload.php ] && php artisan --version >/dev/null 2>&1; then
        touch "$READY"
    else
        echo "Installing PHP packages (first start takes a few minutes)..."
        rm -rf vendor
        composer install --no-interaction --prefer-dist
        touch "$READY"
    fi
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

echo "EngliSom is ready: http://localhost:8000"

exec "$@"
