# How the app uses the API

The Laravel backend is the source of truth for the API
(see `backend/routes/api.php` and the auto docs at `/docs/api`).
This page lists only what the app calls, and where.

Base URL is set at build time: `--dart-define=API_URL=https://englisom.kulmiss.com/api/v1`.
Without it, the app runs on sample data (no server needed).

| What | Call | App code |
|---|---|---|
| Google sign-in | `POST /auth/google` (`id_token`, `device_name`) | `lib/data/auth.dart` |
| Sign out | `POST /auth/logout` (`fcm_token`, so this phone gets no more messages) | `lib/data/auth.dart` |
| Lesson before sign-in | `GET /trial-lesson` | `lib/data/content_repository.dart` |
| Onboarding answers (new learners) | `PATCH /me` (`learning_reason`, `daily_goal`, `reminder_time`, `timezone`) | `lib/data/auth.dart` |
| Settings, shop prices, points rules, app texts, maintenance, oldest version | `GET /config` | `lib/data/settings.dart` |
| Course map (units, lessons, `pack_version`) | `GET /course` | `lib/data/content_repository.dart` |
| One unit for offline use | `GET /units/{id}/pack` | `lib/data/content_repository.dart` |
| Finished lessons, reviews and unit tests | `POST /sync` (`attempts`, deduped by `client_id`) | `lib/data/sync.dart` |
| Quit lessons (hearts only) | `POST /sync` (attempt with `abandoned: true`) | `lib/data/sync.dart` |
| Stats | `GET /me` | `lib/data/progress.dart` |
| Completed lessons, word memory, stars | `GET /progress` | `lib/data/progress.dart` |
| This week's points | `GET /stats/weekly` | `lib/data/progress.dart` |
| Star a word | `PUT /items/{id}/favorite` | queued in `lib/data/sync.dart` |
| Name, avatar, daily goal | `PATCH /me` | queued in `lib/data/sync.dart` |
| Shop | `POST /shop/{key}/buy` (`purchase_id`, needs internet) | `lib/data/progress.dart` |
| Push address of this phone | `POST /devices` (`fcm_token`, `app_version`) | `lib/core/push.dart` |
| Time zone of the phone, when it changed | `PATCH /me` (`timezone`) | `lib/data/sync.dart` |
| Report a word error | `POST /items/{id}/report` | queued |
| Ask to delete the account | `POST /me/deletion-request` | queued |

## Offline rules

- Content: the saved copy opens at once. The app checks `GET /course` in the background and downloads only units whose `pack_version` changed.
- Progress: every finished lesson is saved on the phone first, then sent with `POST /sync` when online (app start, app resume, after a lesson, pull to refresh). The server checks the answers and counts the points; its numbers replace the phone's.
- Stars, profile changes, reports and deletion requests are saved as calls and sent in order when online.
- Shop purchases need internet, because the server checks the points. When the answer is lost, the next try sends the same `purchase_id`, so the points are taken once.
- `pack_version` is different for free and Plus learners, so packs download again after buying Plus.
- A 401 removes the token (the app asks to sign in again); saved results stay on the phone.
- A saved result is dropped only when our own server refuses it (400, 404, 409, 410 or 422 **with** the header `X-EngliSom-Api`). A wrong address, a firewall page, 429 or no internet never delete anything.
- `points_multiplier_ends_at` in `GET /config`: the phone stops double points at that time, also offline.
- A lesson whose words are all Plus-only comes with `is_premium: true` for free learners.
- Pictures and recordings uploaded in the admin panel are saved on the phone after the lessons load (`lib/data/media_cache.dart`). "Wi-Fi only" in Settings stops that on mobile data.

## Not used yet

`resume` state, `placement_level_id`, `/review`, `/badges`, `streak_milestones`, `plus.features`, and the feature switches in `GET /config` (shop, placement test, ...).

## Questions from the admin panel

- A lesson's `questions` are always shown, inside `question_count`; the app fills the rest with questions it makes from the words.
- A unit's `unit_test` opens from the chest at the end of the unit. It costs no hearts, asks each question once, and is passed with `pass_mark` percent.
- A question that cannot be answered (no right answer filled in, or a matching question without "English = Somali" pairs) is left out.
- `item_id` is sent back only when the word is in this lesson or unit.

`learning_reason` values the app sends: `work`, `study`, `travel`, `family`, `fun`.
