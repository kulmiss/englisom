# EngliSom

An English learning app for Somali speakers.

| Folder     | What is inside                              |
|------------|---------------------------------------------|
| `app/`     | Flutter mobile app (works offline)          |
| `backend/` | Laravel API + Filament admin panel (MySQL)  |

Content is organised as **Levels > Lessons > Words/Phrases** (English, Somali, audio, image), plus quizzes and user progress.

## Go live

1. The server: `backend/DEPLOY.md`
2. The app in the Play Store: `app/RELEASE.md`

## Secrets

Never commit `.env` files or keys. Copy `backend/.env.example` to `backend/.env` on your own machine. The same for `app/config/release.json`, `app/android/key.properties`, the signing key and the Firebase file: they stay on your machine or server.
