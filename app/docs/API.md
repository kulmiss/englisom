# API the app expects

This is what the Flutter app calls. The Laravel backend is the source of truth:
if the backend chooses a different shape, change the app to match.

Base URL: `https://englisom.kulmiss.com/api/v1` (set with `--dart-define=API_URL=...`).
Auth: Sanctum bearer token. JSON keys are `snake_case`. Laravel's `{"data": ...}` wrapper is fine.

## Auth

| Method | Path | Body | Answer |
|---|---|---|---|
| POST | `/auth/google` | `{id_token, device_name}` | `{token, user}` |
| POST | `/auth/logout` | – | `{}` |
| GET | `/me` | – | `{user}` |

## Content

`GET /content/levels/{code}` (for example `A1`) returns one level with everything inside.
`version` goes up whenever the admin publishes a change, so the app knows to download again.

```json
{
  "id": 1, "code": "A1", "title": "Bilow", "version": 12,
  "units": [{
    "id": 2, "number": 2, "title": "Qoyska iyo saaxiibada", "grammar_tip": "…",
    "lessons": [{
      "id": 201, "unit_id": 2, "title": "Qoyska", "is_premium": false,
      "items": [{
        "id": 11, "type": "word", "english": "Mother", "somali": "Hooyo",
        "pronunciation": "Ma-dhar",
        "example": "My mother is kind.", "example_somali": "Hooyaday waa qof naxariis badan.",
        "audio_url": "https://…/11.ogg", "image_url": "https://…/11.webp"
      }]
    }]
  }]
}
```

## Progress sync

The app saves what the learner does on the phone and sends it when online.
The server checks the answers and counts the points (the app's numbers are only for showing).

`POST /progress/sync`

```json
{ "events": [
  { "id": 7, "type": "lesson_finished", "at": "2026-12-20T10:00:00Z",
    "payload": { "lesson_id": 201, "seconds": 250, "points_shown": 70,
                 "answers": [{ "item_id": 11, "correct": true }] } },
  { "id": 8, "type": "star", "payload": { "item_id": 11, "starred": true } },
  { "id": 9, "type": "shop_buy", "payload": { "item": "streak_freeze" } },
  { "id": 10, "type": "profile", "payload": { "name": "Amina", "avatar": 2, "daily_goal": 30 } }
]}
```

`lesson_id` is `-1` for a daily review set. Events can arrive twice (retries): use `id` + user to ignore repeats.

Answer: `{ "user": { … } }` with the full, server-checked user:

```json
{
  "name": "Amina Xasan", "avatar": 0, "joined_at": "2026-12-01T00:00:00Z",
  "points": 380, "streak": 8, "hearts": 5, "max_hearts": 5, "next_heart_at": null,
  "daily_goal": 30, "today_points": 10, "week_points": [40, 15, 0, 25, 60, 20, 10],
  "streak_freezes": 0, "plus_until": null,
  "completed": { "101": 1.0, "102": 0.8 },
  "learned_words": [1, 2, 3], "starred_words": [3],
  "memory": { "1": { "strength": 3, "due_at": "2026-12-21T00:00:00Z" } }
}
```

## Other

| Method | Path | Body | Answer |
|---|---|---|---|
| GET | `/settings` | – | `{max_hearts, heart_refill_minutes, heart_refill_price, streak_freeze_price, whatsapp_number, min_app_version, maintenance, features: {…}}` |
| POST | `/reports` | `{item_id, message}` | `{}` (word error report, goes to the admin inbox) |
| POST | `/account/delete-request` | – | `{}` (goes to the admin inbox) |
