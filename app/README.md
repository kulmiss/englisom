# EngliSom app (Flutter)

Android app for learning English, in Somali.

## Run it

```bash
cd app
flutter pub get
flutter run          # on a phone or emulator (Android 8+)
flutter test         # run the tests
```

## Folders

| Folder | What is inside |
|---|---|
| `lib/core/theme/` | Colors, text styles, light and dark theme |
| `lib/core/widgets/` | Shared widgets: buttons, Geelo the camel |
| `lib/core/l10n/` | All Somali texts |
| `lib/features/` | One folder per screen (home, review, words, shop, profile) |

Stack: Riverpod (state), go_router (screens), Dio (API), Drift (offline data).
Font: Nunito (bundled, works offline).
