# EngliSom app (Flutter)

Android app for learning English, in Somali. Android 8+, portrait only.

## Run it

```bash
cd app
flutter pub get
flutter test                 # run the tests
flutter run                  # sample data, no server needed
```

With the Laravel backend running in Docker on your PC (the Android emulator reaches your PC at `10.0.2.2`):

```bash
flutter run \
  --dart-define=API_URL=http://10.0.2.2:8000/api/v1 \
  --dart-define=GOOGLE_SERVER_CLIENT_ID=xxxx.apps.googleusercontent.com
```

`GOOGLE_SERVER_CLIENT_ID` is the **Web** OAuth client id from Google Cloud. Google sign-in on Android also needs an **Android** OAuth client with the package `com.kulmis.englisom` and your signing key's SHA-1.

## Folders

| Folder | What is inside |
|---|---|
| `lib/core/theme/` | Colors, text styles, light and dark theme |
| `lib/core/widgets/` | Shared widgets: buttons, Geelo the camel |
| `lib/core/l10n/` | All Somali texts |
| `lib/data/` | Models, offline database (Drift), API client (Dio), sync, sign-in |
| `lib/features/` | One folder per screen |
| `docs/API.md` | Which API calls the app makes |

Stack: Riverpod (state), go_router (screens), Dio (API), Drift (offline data).
Font: Nunito (bundled, works offline).
