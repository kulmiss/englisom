# How the app uses the API

The Laravel backend is the source of truth for the API
(see `backend/routes/api.php` and the auto docs at `/docs/api`).
This page lists only what the app calls, and where.

Base URL is set at build time: `--dart-define=API_URL=https://englisom.kulmiss.com/api/v1`.
Without it, the app runs on sample data (no server needed).

| What | Call | App code |
|---|---|---|
| Google sign-in | `POST /auth/google` (`id_token`, `device_name`) | `lib/data/auth.dart` |
| Sign out | `POST /auth/logout` | `lib/data/auth.dart` |
| Lesson before sign-in | `GET /trial-lesson` | `lib/data/content_repository.dart` |
| Onboarding answers (new learners) | `PATCH /me` (`learning_reason`, `daily_goal`, `reminder_time`, `timezone`) | `lib/data/auth.dart` |
| Settings, shop prices, WhatsApp number | `GET /config` | `lib/data/settings.dart` |
| Course map (units, lessons, `pack_version`) | `GET /course` | `lib/data/content_repository.dart` |
| One unit for offline use | `GET /units/{id}/pack` | `lib/data/content_repository.dart` |
| Finished lessons and reviews | `POST /sync` (`attempts`, deduped by `client_id`) | `lib/data/sync.dart` |
| Quit lessons (hearts only) | `POST /sync` (attempt with `abandoned: true`) | `lib/data/sync.dart` |
| Stats | `GET /me` | `lib/data/progress.dart` |
| Completed lessons, word memory, stars | `GET /progress` | `lib/data/progress.dart` |
| This week's points | `GET /stats/weekly` | `lib/data/progress.dart` |
| Star a word | `PUT /items/{id}/favorite` | queued in `lib/data/sync.dart` |
| Name, avatar, daily goal | `PATCH /me` | queued in `lib/data/sync.dart` |
| Shop | `POST /shop/{key}/buy` (needs internet) | `lib/data/progress.dart` |
| Report a word error | `POST /items/{id}/report` | queued |
| Ask to delete the account | `POST /me/deletion-request` | queued |

## Offline rules

- Content: the saved copy opens at once. The app checks `GET /course` in the background and downloads only units whose `pack_version` changed.
- Progress: every finished lesson is saved on the phone first, then sent with `POST /sync` when online (app start, app resume, after a lesson, pull to refresh). The server checks the answers and counts the points; its numbers replace the phone's.
- Stars, profile changes, reports and deletion requests are saved as calls and sent in order when online.
- Shop purchases need internet, because the server checks the points.
- `pack_version` is different for free and Plus learners, so packs download again after buying Plus.
- A 401 removes the token (the app asks to sign in again); saved results stay on the phone. 408 and 429 are retried later, never dropped.

## Not used yet

The pack's hand-made `questions` and the `unit_test` (the app builds questions from the items for now), `resume` state, `placement_level_id`, `/review`, `/badges`, `/devices`.

`learning_reason` values the app sends: `work`, `study`, `travel`, `family`, `fun`.
