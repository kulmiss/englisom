# Put EngliSom on the live server

Server: shared hosting with cPanel and SSH. Address: **https://englisom.kulmiss.com**

Do the "first time" part once. After that, use "Update" for each new version.

## First time

### 1. In cPanel

1. **PHP version**: open *MultiPHP Manager* (or *Select PHP Version*) and choose **PHP 8.3** (or newer) for `englisom.kulmiss.com`.
   Turn on these extensions if you see a list: `pdo_mysql`, `mbstring`, `intl`, `gd`, `zip`, `bcmath`, `fileinfo`, `exif`, `openssl`.
2. **Database**: open *MySQL Database Wizard*. Make a database and a user, give the user **All privileges**. Write down the 3 names and the password.
3. **Subdomain**: open *Domains* (or *Subdomains*), add `englisom.kulmiss.com`, and set the **document root** to:
   `englisom/backend/public`
4. **SSL**: open *SSL/TLS Status* and run AutoSSL for the subdomain, so it works with `https://`.

### 2. On the server (SSH)

```sh
cd ~
php -v                    # must say 8.3 or newer. If not, ask hosting support which command is PHP 8.3 (for example "ea-php83").
composer -V               # if "not found", see the note below
git clone https://github.com/kulmiss/englisom.git
cd englisom/backend
composer install --no-dev --optimize-autoloader
cp .env.example .env
php artisan key:generate
nano .env                 # fill in the values from the list below, then Ctrl+O, Enter, Ctrl+X
php artisan migrate --force
php artisan db:seed --class=AppDataSeeder --force   # starting badges and shop items
php artisan storage:link
php artisan englisom:admin                          # your admin email and password
php artisan optimize
```

No `composer`? Run this once, then use `php ~/composer.phar` instead of `composer`:

```sh
cd ~ && curl -sS https://getcomposer.org/installer | php
```

### 3. Values in `.env` on the server

```
APP_ENV=production
APP_DEBUG=false
APP_URL=https://englisom.kulmiss.com
LOG_LEVEL=error

DB_CONNECTION=mysql
DB_HOST=localhost
DB_PORT=3306
DB_DATABASE=(your cPanel database name)
DB_USERNAME=(your cPanel database user)
DB_PASSWORD=(the password)

GOOGLE_CLIENT_IDS=(Android OAuth client id from Firebase, when the app is ready)
FIREBASE_CREDENTIALS=/home/(your cPanel user)/secrets/firebase.json
```

`APP_DEBUG=false` is important: it hides error details from the public.

The Firebase file is a secret. Put it in `~/secrets/` (outside the `englisom` folder), never in git.

### 4. Cron job (cPanel > Cron Jobs)

Add one job, **every minute** (`* * * * *`):

```
cd /home/YOUR_CPANEL_USER/englisom/backend && php artisan schedule:run >> /dev/null 2>&1
```

This runs CSV imports, push announcements, Plus reminders and the weekly summary.

### 5. Check it

- https://englisom.kulmiss.com/up shows a green page.
- https://englisom.kulmiss.com/admin opens the admin login.
- https://englisom.kulmiss.com/api/v1/config shows JSON.
- https://englisom.kulmiss.com/docs/api shows the API docs (after you log in to the admin).

## Update (each new version)

After a PR is merged on GitHub:

```sh
cd ~/englisom/backend
sh deploy.sh
```

It turns on maintenance mode, pulls the code, installs packages, updates the database and turns maintenance mode off.

## Backups (manual)

Before a big update, and every week:

- cPanel > *Backup* > **Download a MySQL Database Backup**, or by SSH:

```sh
mysqldump -u DB_USER -p DB_NAME > ~/backups/englisom-$(date +%F).sql
```

- Also download `~/englisom/backend/storage/app/public` (audio and images) now and then.

## If something goes wrong

- See the last errors: `tail -50 ~/englisom/backend/storage/logs/laravel.log`
- After changing `.env`: `php artisan optimize:clear && php artisan optimize`
- A "500" error after an update: run `sh deploy.sh` again, then check the log.
