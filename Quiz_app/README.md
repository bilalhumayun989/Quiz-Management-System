# BroshTech ExamPrep — Android release and Play Store checklist

Flutter quiz preparation app by **BroshTech**. This guide records the current Android app identity and what to prepare before sharing it or submitting it to Google Play.

## Current app details

| Item | Current value |
| --- | --- |
| Store/display name | ExamPrep |
| Company / developer brand | BroshTech |
| Android package name (application ID) | `com.broshtech.examprep` |
| App version | `1.0.0` (version code `1`) |
| Backend API default | `http://187.127.204.45:5005` |
| Android launcher icon files | `android/app/src/main/res/mipmap-*/ic_launcher.png` |
| App artwork assets | `asserts/examprep.png`, `asserts/examprep_app_favioicon.png` |

**Package name is not the AAB filename.** `com.broshtech.examprep` is the unique Android application ID that identifies the app on Android and Google Play. The Android App Bundle is a file, usually named `app-release.aab`, generated at `build/app/outputs/bundle/release/app-release.aab`. You can rename the file before uploading; renaming it does not change the package name inside it.

The chosen ID is set in both `namespace` and `applicationId` in `android/app/build.gradle.kts`; `MainActivity.kt` uses the matching Kotlin package. **Confirm this exact ID with the boss and verify it is available before the first Play Store upload.** Google Play treats the ID as permanent after publication; changing it later creates a different app listing. Keep this same ID for every release.

## App description for the store listing

**Short description**

Practice smarter with quick quizzes, topic-based learning, and progress tracking.

## Privacy policy

The app does not include an in-app privacy policy page. Google Play still requires a publicly accessible privacy policy URL for the store listing; publish your finalized policy on a website over HTTPS before submitting the app.

## Account deletion

Users can request account deletion from **Profile → Delete account**. Deletion is scheduled for 14 days later. Signing in with the account password during that period cancels deletion and restores access. After 14 days, the server cleanup permanently deletes the account and linked quiz, reward, and purchase records; the account cannot then be recovered.

**Full description**

BroshTech ExamPrep helps learners build knowledge with short, focused quizzes. Explore topics, answer practice questions, review your results, and track your learning progress in one place. Create an account to save your quiz history and continue learning across sessions. ExamPrep is designed for students and anyone who wants a simple way to practice and strengthen what they know.

Review this copy against the finished app before submitting. Only claim features that are available and working in the submitted version.

## Token rules

| Account type | Daily UTC refill | Rewarded ad | Balance cap |
| --- | ---: | ---: | --- |
| Free | 50 tokens | +16 tokens per verified reward | None |
| Premium | 125 tokens | +16 tokens per verified reward | None |

The daily refill sets the balance to the account's daily amount; it does not add another 50 or 125 to the previous balance. Each ad adds 16 immediately with no cap, so a balance can exceed the daily amount. At the next UTC-day refill, the balance resets to 50 or 125. The existing quiz cost (25 tokens) and perfect-score refund (13 tokens) stay the same. Free and premium accounts use the same ad reward.

Premium access is granted only after the server verifies a Google Play purchase. It includes 125 daily tokens and hides dashboard banner ads; the same rewarded ads still add 16 tokens. The app supports `premium_lifetime` (one-time), `premium_monthly`, and `premium_yearly` (subscriptions). Create these exact IDs as active products in Google Play Console. Configure the server with a Google service account that has Play Console access:

```env
GOOGLE_PLAY_PACKAGE_NAME=com.broshtech.examprep
GOOGLE_PLAY_SERVICE_ACCOUNT_JSON={"type":"service_account", ...}
```

Keep the service account JSON secret on the server. The server checks stored purchases with the Google Play Developer API whenever the authenticated app requests premium status; expiry and refunds are reflected on the next status refresh. Existing `is_premium` remains available for trusted administrative grants. A restore action replays Play-owned purchases to the server.

For local development only, a trusted database operator can still mark an account premium with:

```sql
UPDATE users
SET is_premium = TRUE,
    token_balance = 125,
    token_refresh_date = (NOW() AT TIME ZONE 'UTC')::DATE
WHERE email = LOWER('test-account@example.com');
```

## Assets and test account to prepare

- **App icon:** the Android launcher icon is currently stored in the mipmap folders listed above. Prepare a clean, high-resolution 512 × 512 PNG for the Play Store listing, and make sure it matches the icon shown in the app.
- **Screenshots:** capture real screens from the finished app on a phone. Include useful views such as Home, Explore, a quiz question, results, and Progress. Do not use mockups that imply unavailable features.
- **Feature graphic:** prepare a 1024 × 500 store banner if requested by Play Console.
- **Reviewer login:** create a dedicated test account that already works against the production/review backend. Record its username/email and password in the Play Console app-access instructions. Do not put a real user's credentials, production secrets, or passwords in this public README or source control.
- **Privacy policy:** publish a URL describing account data, quiz history, and advertising/data handling before submission if Play Console requires it.

## Build and test the Android App Bundle

From this `Quiz_app` directory:

```sh
flutter pub get
flutter build appbundle --release
```

The AAB should be at:

```text
build/app/outputs/bundle/release/app-release.aab
```

The current Gradle release configuration uses the **debug signing key** for local testing. Before publishing, configure a private release/upload keystore and keep the keystore and passwords out of Git. Enroll in Play App Signing and keep secure backups of the upload key. Install and test the release build, verify login against the intended API, and test the reviewer account before uploading.

## When to submit

Submit only after the package ID is final, the release AAB is signed with the upload key, the installed release build works, the test account can log in, and the listing assets, description, privacy policy, and Play Console declarations are ready. Start with an internal test in Play Console; fix any issues reported by testers or Play review before promoting the release to wider testing or production. New developer accounts may have additional testing or verification requirements shown in Play Console.

## Run locally

The configured default API is `http://187.127.204.45:5005`. Override it only when intentionally targeting another backend:

```sh
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:5005
```

`10.0.2.2` is for an Android emulator reaching a development server on the host computer. A physical phone needs a reachable server address; `localhost` on the phone refers to the phone itself.

## Flutter source layout

- `lib/main.dart`: app entry point and theme setup.
- `lib/screens/`: app shell and individual home, explore, authentication, quiz, results, progress, and profile screens.
- `lib/core/`: HTTP client for the existing API.
- `lib/models/`: quiz question and result models.
- `lib/theme/`: app colors and backend URL.
- `lib/widgets/`: shared UI components.

## Before public release: backend security and Play Console rules

The current API address uses plain HTTP. Move the production API to HTTPS and update `API_BASE_URL` before inviting real users to sign in; do not send account passwords over an unencrypted connection.

For personal Play Console developer accounts created after November 13, 2023, Google currently requires a qualifying closed test with at least 12 opted-in testers continuously for 14 days before applying for production access. This requirement does not apply to every account type; follow the exact checklist shown in your Play Console.

Official references:

- [Play Store preview asset requirements](https://support.google.com/googleplay/android-developer/answer/9866151)
- [App access and test credentials](https://support.google.com/googleplay/android-developer/answer/14151465)
- [Testing tracks and testing requirements](https://support.google.com/googleplay/android-developer/answer/9845334)
