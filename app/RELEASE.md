# Put the app in the Play Store

Do the server first (`backend/DEPLOY.md`), because the app needs it.
Nothing you make here goes in git: keep the key, the passwords and `config/release.json` safe on your own computer.

## 1. Make your signing key (once)

```sh
keytool -genkey -v -keystore ~/englisom-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Make a copy of this file and its password in a safe place. Then make `app/android/key.properties`:

```
storeFile=/full/path/to/englisom-upload.jks
storePassword=your password
keyAlias=upload
keyPassword=your password
```

Without this file a release build still works on your own phone, but the Play Store refuses it.

## 2. Google sign-in

In [Google Cloud](https://console.cloud.google.com/apis/credentials), make two OAuth client ids in the same project:

1. **Android**: package `com.kulmis.englisom` and the SHA-1 of your key:
   `keytool -list -v -keystore ~/englisom-upload.jks -alias upload`
2. **Web**: this id goes in two places: `GOOGLE_SERVER_CLIENT_ID` (step 4) and `GOOGLE_CLIENT_IDS` in the server's `.env`.

After the first upload, Google signs the app with its own key. Open *Play Console > App integrity*, copy that SHA-1 and make one more **Android** client id with it. Without it, sign-in fails for people who install from the store.

## 3. Push messages (you can do this later)

1. Make a project in [Firebase](https://console.firebase.google.com) and add an Android app with the package `com.kulmis.englisom`.
2. In *Project settings*, find these for step 4: Web API key, App ID, Sender ID (*Cloud Messaging*), Project ID.
3. In *Service accounts*, make a new private key. Put that file on the **server** (see `FIREBASE_CREDENTIALS` in `backend/DEPLOY.md`), never in the app.

## 4. Build

You need Java 21 (Android Studio brings its own; `flutter doctor -v` shows which one is used). With Java 17 the release build stops with a "lint" error.

```sh
cd app
cp config/release.example.json config/release.json     # once, then fill in your values
flutter build appbundle --release --dart-define-from-file=config/release.json
```

Upload `build/app/outputs/bundle/release/app-release.aab`.

For each new version, first make the number higher in `pubspec.yaml`, for example `version: 1.0.1+2` (the part after `+` must always go up).

Try it on a real phone before you upload: sign in, do a lesson without internet, turn internet on, and check that the points are in the admin panel.

## 5. Play Console

- Privacy policy: `https://englisom.kulmiss.com/privacy`
- Delete account address: `https://englisom.kulmiss.com/delete-account`
- *Data safety*: the app collects name, email, learning progress and (with push) a device id. It is sent over https, is not sold, and the learner can ask to delete it.
- *App access*: the app needs Google sign-in, so give Google's reviewers a test account.
- A new **personal** account must first run a closed test with at least 12 testers for 14 days before Google allows the public release ([Google's rule](https://support.google.com/googleplay/android-developer/answer/14151465), check it for changes).

## Oldest version

In the admin panel, *Settings > Minimum app version* makes older versions show "update the app". Change it only after the new version is live in the store.
