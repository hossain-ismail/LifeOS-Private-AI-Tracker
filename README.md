# LifeOS — Private AI Life Tracker

**Your money, your time and your health in one app, kept on your phone.**
No account. No cloud. No ads. No tracking. It works fully offline, in English and Bangla, with a small AI model that runs on the phone itself.

![Platform](https://img.shields.io/badge/platform-Android-3DDC84?logo=android&logoColor=white)
![Flutter](https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.14-0175C2?logo=dart&logoColor=white)
![Tests](https://img.shields.io/badge/tests-3%2C974%20passing-brightgreen)
![Offline first](https://img.shields.io/badge/offline-first-1c7c4a)
![Languages](https://img.shields.io/badge/languages-English%20%7C%20%E0%A6%AC%E0%A6%BE%E0%A6%82%E0%A6%B2%E0%A6%BE-orange)

By **CodeNestify** · Package `com.codenestify.lifeos` · Version 1.1.3 · **Google Play edition**

> **About this edition.** This is the build prepared for Google Play. It leaves out the medical features (blood pressure, blood sugar, heart rate, medicines and prescriptions) because Google requires an organization account for medical apps. The full app, with those features, is on the `main` branch. The code for them is still here: one switch, `Edition.medical` in `lib/app/edition.dart`, turns them off.

## Demo

[![Watch the demo video](readme-media/01-home.jpg)](readme-media/lifeos-demo.mp4)

▶ **[Watch the full-quality demo video on Google Drive](https://drive.google.com/file/d/1WQoxJajrIdFugwIoJyoPwM5g0cxjo2J3/view?usp=drive_link)** (1920×1080).

The picture above opens a smaller copy of the video, which is stored in this repository (`readme-media/lifeos-demo.mp4`, about 70 seconds).

## Download

**[Download LifeOS 1.1.3 for Android (APK, 122 MB)](https://drive.google.com/file/d/1hM0vr00aFKJq2JCdRAjsyHbL4DgJ-H7Q/view?usp=sharing)**

For 64-bit Android phones running Android 7.0 or newer. This is a test build, not the Google Play version.

1. Open the link on your phone and tap **Download**. Google Drive cannot scan files this big for viruses, so it shows a warning: tap **Download anyway**.
2. Open the downloaded file. If Android asks, allow your browser or file manager to **install unknown apps**, then tap **Install**.
3. Open LifeOS. On first run it offers to download the small AI model (about 462 MiB, Wi-Fi recommended). You can skip it and use the rest of the app.

The app sends nothing anywhere; the model download is its only network use.

## Screenshots

| Home | Month-end forecast | Money reports |
|:---:|:---:|:---:|
| <img src="readme-media/01-home.jpg" width="230"> | <img src="readme-media/02-forecast.jpg" width="230"> | <img src="readme-media/03-money.jpg" width="230"> |

| Time reports | Quick add in chat | Ask about your data |
|:---:|:---:|:---:|
| <img src="readme-media/04-time.jpg" width="230"> | <img src="readme-media/05-quick-add.jpg" width="230"> | <img src="readme-media/06-ask.jpg" width="230"> |

| Health charts | Bangla, English, light and dark |
|:---:|:---:|
| <img src="readme-media/07-health.jpg" width="230"> | <img src="readme-media/08-languages-dark.jpg" width="230"> |

More screens:

| Money list | Health charts | Goals |
|:---:|:---:|:---:|
| <img src="readme-media/09-money-list.jpg" width="230"> | <img src="readme-media/10-health-charts.jpg" width="230"> | <img src="readme-media/11-goals.jpg" width="230"> |

| Budgets | Notes you can ask about | Backup and export |
|:---:|:---:|:---:|
| <img src="readme-media/12-budgets.jpg" width="230"> | <img src="readme-media/13-notes.jpg" width="230"> | <img src="readme-media/14-backup.jpg" width="230"> |

## Features

**Money**
- Accounts (cash, bank, mobile wallet), expenses, income and transfers between accounts
- Monthly and weekly budgets with alerts, savings goals, reports by category
- Month-end spending forecast built from your own records

**Time**
- Log time against activity categories (work, study, rest and your own)
- Daily and weekly totals, charts and goals

**Health**
- Weight, sleep, exercise and meals, with trend charts
- Optional step counting from the phone's step sensor

**Goals and documents**
- Goals for saving, time and health
- Save notes and lists, and search them offline (full-text search that handles Bangla)

**Assistant**
- **Quick add:** type "lunch 250, studied 2 hours, weight 70.5 kg" and get cards to check and save
- **Ask:** questions such as "How much did I spend this month?" or "Can I afford a 20,000 phone?" answered from your own records, with every number calculated in code
- Understands English, Bangla and Banglish (Bangla in English letters)

**Everything else**
- PIN and fingerprint app lock
- Encrypted backup and restore, and spreadsheet (CSV) export
- Responsive layout for phones and tablets, large text, light and dark theme
- Local reminders for budgets

## How the AI works (and what it does not do)

LifeOS has two separate parts, so the AI can never make up your numbers.

1. **Rules in Dart (no model needed).** The Ask chat, budgets, goals, steps and the Home summary are answered by plain code: a parser reads the question, an executor calculates from your database, and fixed sentence templates write the answer in your language. These work with no model installed.
2. **An on-device language model.** **Qwen3 0.6B** (4-bit GGUF, 484,220,320 bytes, Apache-2.0) runs through **llama.cpp** using the Dart package [`llamadart`](https://pub.dev/packages/llamadart). It is used only in Quick add, to read messy text into records. It is not a general chatbot.

Safety nets around the model:
- the answer is forced into a JSON schema;
- any number the model returns must appear in the user's own message, or it is dropped;
- names (accounts, categories) can only come from the user's own lists;
- nothing is saved until the user presses **Save** on the card.

**The model is not in the APK.** On first run the app downloads it once (about 462 MiB) over Wi-Fi from a Hugging Face file pinned to one commit, checks its size and SHA-256, and supports resuming after an interruption. The phone's RAM and free storage are checked first; if it cannot take the model, the app says why and keeps working with the rules. Settings has an optional bigger 8-bit model for phones with enough memory.

## Privacy and security

| | |
|---|---|
| Where data lives | Only on the phone, in one SQLite database file |
| Encryption | SQLite3MultipleCiphers; random 256-bit key kept in the Android Keystore. The app refuses to start if encryption is not really active |
| Lost key | Detected and reported; a new key is never made silently over existing data |
| App lock | PIN (stored only as a hash) and/or biometric |
| Cloud backup | Android's own backup is turned off |
| Backups | Your file, encrypted with AES-256-GCM (PBKDF2, 150,000 iterations) under your password |
| Trackers | None: no analytics, ads or crash-report services |
| Network | Used only to download the AI model (Hugging Face sees the phone's IP address) |

Permissions: `INTERNET`, `ACCESS_NETWORK_STATE` (Wi-Fi vs mobile data before the download), `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED` (re-plan reminders), `ACTIVITY_RECOGNITION` (only if you turn on step counting), `VIBRATE`, and the biometric permissions.

> LifeOS is a record-keeping tool. It is **not a medical device** and gives no diagnosis or dose advice.

## Tech stack

| Area | Tools |
|---|---|
| App | Flutter 3.50, Dart 3.14 (Android first) |
| State and navigation | GetX |
| Database | Drift (SQLite) with SQLite3MultipleCiphers, FTS5 full-text search |
| On-device AI | llamadart (llama.cpp), GGUF models |
| Security | Android Keystore (`flutter_secure_storage`), `local_auth`, `cryptography` |
| Native code | Kotlin (device RAM/storage, Wi-Fi check) via platform channels |
| Testing | `flutter_test`, Drift `SchemaVerifier` migration tests |

## Project structure

```
lib/
  app/        shell, routes, theme, translations (English + Bangla), startup
  core/       database (encrypted), device info, layout/scale, security
  shared/     formatting, time zone clock, shared widgets
  features/
    ai/         ask (rules), chat, guardrails, quickadd, models (download + engine)
    finance/    accounts, transactions, budgets
    time/       time log and reports
    health/     records, meals (the medicines code is switched off in this edition)
    goals/  documents/  steps/  dashboard/  backup/  app_lock/  profile/  settings/  onboarding/
assets/       word lists, guardrail rules, model catalog, fonts
drift_schemas/  one schema snapshot per database version (v1 to v11)
test/         unit, widget, migration and flow tests (mirrors lib/)
readme-media/   screenshots and demo video used in this README
```

Each feature follows the same layers: `domain` (plain Dart rules and use cases), `data` (Drift tables, DAOs, repositories) and `presentation` (GetX controllers and widgets).

## Getting started

**You need:** Flutter 3.50 (Dart 3.14 or newer), Android Studio with an Android SDK and NDK, and internet for the first build.

```bash
git clone https://github.com/hossain-ismail/LifeOS-Private-AI-Tracker.git
cd LifeOS-Private-AI-Tracker
flutter pub get
flutter run            # a phone or emulator; Android 7.0 (API 24) or newer
```

- The first Android build downloads the prebuilt native libraries that `llamadart` needs, so it is slow and needs internet.
- On first launch the app offers to download the AI model (Wi-Fi recommended). You can use the app without it.
- Generated Drift files (`*.g.dart`) are committed. After changing a table or DAO, regenerate them with `dart run build_runner build --delete-conflicting-outputs`.

### Run the checks

```bash
flutter analyze
flutter test           # about 3,950 tests, a couple of minutes
```

### Changing the database

Raise `schemaVersion` in `lib/core/database/app_database.dart`, add an `if (from < N)` step, then:

```bash
dart run drift_dev schema dump lib/core/database/app_database.dart drift_schemas/
dart run drift_dev schema generate drift_schemas/ test/generated_migrations/
```

Add or extend a case in `test/core/database/migration_test.dart` so that data from the old version is proven to survive.

## Building a release

Release builds are signed with your own upload key, read from `android/key.properties` (this file and any `.jks` are git-ignored; never commit them):

```properties
storePassword=...
keyPassword=...
keyAlias=upload
storeFile=/absolute/path/to/upload-keystore.jks
```

```bash
flutter build appbundle --release   # Google Play bundle: build/app/outputs/bundle/release/app-release.aab
flutter build apk --release         # installable file for testing
```

Without `key.properties`, `flutter build appbundle` stops with a clear message (so a debug-signed bundle is never uploaded), and `flutter build apk --release` falls back to the debug key for local testing only. Raise the number after `+` in `version:` in `pubspec.yaml` for every Play upload.

## Testing

About **3,950 automated tests** cover the rules and use cases, the database (including every migration from v1 to v11 with data kept), the encryption and key handling, the AI download and setup states, widgets, full user flows, and a responsive matrix (phone and tablet sizes, text scale up to ×2, English and Bangla, light and dark). Important logic is also checked with mutation tests: the code is broken on purpose, and the tests must fail.

## Status and honest limits

- **Platform:** Android. The `ios/` folder exists but iOS has not been built or tested.
- **Google Play:** release is being prepared (internal signing is set up; closed testing comes next). It is not on the Play Store yet.
- **Ask accuracy:** Ask is rule-based, so it handles common question patterns well but not every phrasing. In a manual review of a 600-question test set, only about 55–60% of answers were fully correct, and the rest were "not tracked" or wrong. Making it say "I can't answer that" instead of giving a wrong number is the next planned improvement.
- **Model size:** the on-device model is small (0.6B parameters) and can misread complicated or very informal text; the app then asks you or says it did not understand instead of guessing.
- **App size:** the release APK is large (about 264 MB with every CPU type); a Play bundle downloads about 48 MB per phone, plus the model.
- **Voice input** was removed; the app asks for no microphone permission.

## License

No license has been chosen yet, so all rights are reserved by the author. Please ask before reusing the code.

## Author

**Md. Ismail Hossain**, Flutter developer, Dhaka, Bangladesh. GitHub: [@hossain-ismail](https://github.com/hossain-ismail)
