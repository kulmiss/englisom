# EngliSom: Decisions

This file lists the product decisions for EngliSom, an English learning app for Somali speakers.
When a decision changes, update it here.

Last updated: 2026-12-20

## Learners and levels

- For adults. Minimum age: **13**.
- Covers all levels. Build **A1 only** first.
- The placement test is **optional**. It unlocks content up to the learner's level.
- Unit skip test: yes. Lessons unlock in order, and a test lets the learner skip ahead.
- English variety: **American English**.

## Content

- Structure: **Level > Unit (topic) > Lesson > Items** (words and phrases).
- Vocabulary and phrases first. About **300 words** for v1: about **10 A1 units** of about 30 words each.
- A **unit 0** teaches the English alphabet.
- Topics: daily basics first, then practical topics.
- Each unit has a short **grammar tip card** in Somali.
- No "new content" badge.
- Each item has: English, Somali, audio, an image (nouns only), one example sentence, and pronunciation help written in Somali letters.
- The Somali translation fades out as the level goes up.
- Content is drafted by AI (Claude, as CSV files), reviewed by the admin, and goes from **draft to publish**.
- The admin can mark any content as premium.
- Content updates in the app automatically, at any time.
- Content follows Islamic-friendly rules.
- Example sentences use Somali names.
- Somali text uses standard Somali spelling. The person checks all Somali text.
- The learning reason the learner picks tailors which topics they see.

## Audio and images

- Audio: free open-source TTS (**Kokoro or Piper**), generated on the person's PC as files and uploaded. Real recordings later.
- Slow audio button.
- Audio format: **Opus (OGG)**.
- Images for nouns only. Resized automatically and saved as **WebP**.
- Media files are stored on the shared hosting.

## Quizzes and learning

- Quiz types: multiple choice, matching, typing, listening, and **sentence building**.
- Quizzes go both directions (English to Somali and Somali to English).
- Typing quizzes forgive small typos.
- The admin sets the pass mark for unit tests.
- After an answer, show the correct answer and an explanation in **Somali**.
- Audio questions have a "can't listen now" skip.
- Lessons can be retried for fewer points.
- If the learner leaves mid-lesson, they can resume later.
- When the admin edits content, learner progress is kept.
- Wrong questions repeat at the end of the lesson.
- Spaced repetition: yes. Review comes as a daily review set and as old words mixed into new lessons.
- Review earns fewer points than new lessons.
- The admin sets the lesson length.
- Favorite words: yes.
- Later: pronunciation practice, word search, certificates.

## Motivation

- **Points** per lesson, per correct answer, and as a streak bonus.
- **Streak** is daily and resets at the learner's local midnight. A streak freeze can be bought with points. A lost streak can be repaired with points within 24 hours. The admin sets the streak milestones.
- **Hearts** are called **"wadnaha"** in the app. Free users have hearts and Plus users have unlimited hearts. The admin sets the number of hearts and the refill time. Hearts also refill by doing practice.
- The learner picks their daily goal.
- The learner picks their reminder time.
- A weekly progress summary, shown in the app and sent as a push.
- A streak share card for WhatsApp and TikTok.
- The admin schedules double-points events.
- Seasonal Geelo themes for Ramadan and Eid.
- Notifications: none at night, and at most **2 pushes per day**.
- Basic badges.
- Perfect lesson bonus.
- **Shop:** the currency is points (**Dhibco**). At launch the shop sells streak freezes and hearts.
- Weekly leagues later, but plan the database for them now.
- Social features later.

## App

- **Android only.** Minimum Android 8 (API 26). Download size under 20 MB.
- App UI in **Somali only**.
- **Onboarding in 6 steps:** goal, learning reason, daily time, reminder time, level test, sign in.
- Lessons work **fully offline**.
- Lesson packs are downloaded **per unit**, both automatically and with a manual download button. No storage management screen.
- Data on the phone is stored with **Drift (SQLite)**.
- Progress made offline syncs automatically when the phone is back online.
- Account required, with **Google login only**.
- A learner can try **1 lesson** before signing in with Google.
- A learner can log in on any number of devices.
- The learner stays logged in until they log out.
- Profile: name, avatar, and stats. The display name comes from Google and can be edited. The avatar is a **Geelo avatar** the learner picks (not the Google photo).
- Inactive accounts are kept forever.
- Account deletion: the learner requests it in the app and the admin approves it.
- "Report error" button on words. Reports go to the admin inbox.
- Dark mode: yes. It follows the phone's setting.
- Sound effects, with a mute option.
- Haptics (vibration) on answers, with an off switch.
- Default text size only (no text size setting).
- No data saver mode.
- Push notifications through **Firebase**, including announcements sent from the admin.
- Firebase **Crashlytics and Analytics**.
- Force update: the admin sets a minimum app version.
- App UI texts (translations) are editable in the admin panel.
- Feature switches in the admin panel turn features on or off.
- Maintenance mode switch in the admin panel.
- Ask for a Play Store rating after wins.
- WhatsApp support link. The admin sets the number.
- No ads.

## App screens and behavior

- **Startup:** a splash of about 1 second with Geelo on navy, then a welcome screen for new learners or the home path for returning ones.
- **5 tabs:** Home, Review, Words, Shop, Profile.
- Progress rings on each lesson.
- Portrait only.
- Animations are reduced automatically on old phones.
- Audio autoplay is a setting.
- Typing quizzes also have a word-bank option.
- The Plus paywall shows **only when hearts run out**.
- **Words tab:** shows learned and starred words, with a filter.
- **Lesson end screen:** points, accuracy, time, and words learned.
- Combo messages for answer streaks inside a lesson.
- Full-screen celebration when the daily goal is reached.
- Pull to refresh on the home screen.
- No offline indicator.
- Friendly error messages from Geelo.
- Logout warns the learner if their progress hasn't synced yet.
- Profile shows a gold Plus badge and the days left of Plus.

## Design

- **Original game style** with a lesson path (design option B) and a premium look.
- Mascot: **Geelo**, an original camel.
- Geelo is animated with **Lottie**.
- The app icon is Geelo's face.
- Font: **Nunito**.

## Premium: EngliSom Plus

- Free and premium. Premium is called **EngliSom Plus**.
- Monthly and yearly plans, with no free trial.
- The admin decides what Plus includes and sets all prices.
- Payments are made manually (EVC Plus or Zaad), and the admin grants Plus with an expiry date. Online payment can be added later.
- No promo codes. Referral rewards later.
- How to buy Plus: the learner contacts us on WhatsApp, pays with EVC Plus or Zaad, and the admin activates Plus. Confirmed: the person already sells premium this way in their other apps.
- A push reminder is sent 3 days before Plus expires.

## Admin panel (Filament)

- URL: `/admin`. In English. One admin, who logs in with a **separate email and password** (not Google).
- EngliSom colors and logo.
- Dashboard with key numbers and charts.
- Nested editing: Level > Unit > Lesson > Items, with drag-and-drop ordering.
- Phone-style lesson preview.
- Bulk import from CSV and Excel. CSV export.
- User management: view, block, edit, grant Plus, and reset hearts.
- One settings page for all app settings (prices, hearts, refill time, minimum version, WhatsApp number, and more).
- Activity log.
- One inbox for word error reports and account deletion requests.
- Badges and shop items are editable.

## Backend and hosting

- Laravel API, MySQL, Sanctum auth.
- The server checks and calculates points, so the app can't cheat.
- API rate limiting.
- API docs are generated automatically.
- **Shared hosting**, with SSH and terminal access.
- Production domain: **englisom.kulmiss.com**.
- Local development runs in **Docker** on the person's Windows PC.
- Manual database backups.
- Scheduled jobs run with a **cPanel cron** job.
- Deploy with **git on the server** over SSH.
- **No staging server:** one live server only. Test locally and in CI.
- No automatic error alerts (Crashlytics covers the app).

## Launch and marketing

- v1 launches when **all of A1** is complete.
- Launch focus: **Somalia**.
- Marketing: **TikTok only**.
- A one-page landing website with the Play Store link, the privacy policy page, and the account deletion page.
- The Play Store listing is in Somali and English.
- Android package name: `com.kulmis.englisom`.
- Play Store category: Education.

## Legal and publishing

- Claude drafts the privacy policy and terms.
- The person has a Google Play developer account.

## How we work

- Build order: backend and admin panel first. The Flutter app is now being built in parallel, in a separate thread.
- Claude builds everything and writes short notes that explain each step in simple English.
- Small PRs. The person approves every push, PR, and repo change first.
- Testing is done by the person only.
- CI runs automated tests for both the backend and the app.
- Never commit `.env` files or secrets.
- The repo is public for CI now and will be made private later.
- No deadline.
