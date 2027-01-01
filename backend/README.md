# EngliSom backend

The Laravel API and the Filament admin panel for EngliSom.

- Laravel 13, PHP 8.3, MySQL 8
- Admin panel: Filament (at `/admin`)
- API login tokens: Sanctum

## Run it on your PC with Docker (Windows)

You need:
- [Docker Desktop](https://www.docker.com/products/docker-desktop/) (turn on "Use WSL 2" when it asks)
- [Git for Windows](https://git-scm.com/download/win)

Steps (in PowerShell):

```powershell
git clone https://github.com/kulmiss/englisom.git
cd englisom\backend
docker compose up -d --build
```

The first start takes a few minutes. It installs PHP packages, makes your `.env` file and creates the tables.

Wait until `docker compose logs app` shows `EngliSom is ready`. Don't run `composer install` yourself: the app does it, and two installs at once break each other.

Then make your admin account (it asks for email and password):

```powershell
docker compose exec app php artisan englisom:admin
```

Then open:

| What | Address |
|---|---|
| App / API | http://localhost:8000 |
| Admin panel | http://localhost:8000/admin |
| Database (phpMyAdmin) | http://localhost:8080 |

Useful commands:

```powershell
docker compose logs -f app                 # see what the app is doing
docker compose exec app php artisan test   # run the tests
docker compose exec app php artisan db:seed                # add sample content (A1 Greetings)
docker compose exec app php artisan migrate:fresh --seed   # reset the database (deletes all local data)
docker compose down                        # stop everything
```

The local database password (`secret`) is only for your PC. The live server uses its own password in its own `.env` file.

## What is where

| Part | Where |
|---|---|
| Admin panel | `/admin` (Filament, in `app/Filament`) |
| API for the app | `/api/v1/...` (routes in `routes/api.php`, code in `app/Http/Controllers/Api`) |
| API docs | `/docs/api` (made automatically; admin only on the live server) |
| Points, streak, hearts | `app/Services` (the server decides points, so the app can't cheat) |
| Default settings | `config/englisom.php` (the admin changes them on the Settings page) |
| Scheduled jobs | `routes/console.php` |

## Put it online

See [DEPLOY.md](DEPLOY.md).

## Secrets

Never commit `.env`. Only `.env.example` goes into git.
