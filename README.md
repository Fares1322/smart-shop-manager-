# Smart Shop Manager

Flutter starter project for Android with Firebase Authentication.

## Included
- Flutter app source (`lib/main.dart`)
- Dependencies (`pubspec.yaml`)
- Existing Firebase Android configuration (`android/app/google-services.json`)
- GitHub Actions workflow to generate Android platform scaffolding and build a release APK.

## Upload to GitHub
Extract this ZIP and upload its **contents** to the root of:
`Fares1322/smart-shop-manager-`

Do not upload the outer folder itself. The repository root should contain:
- `pubspec.yaml`
- `lib/`
- `android/app/google-services.json`
- `.github/workflows/build-android.yml`

Keep Firestore rules closed until tenant-isolation rules are implemented and tested.

## Build APK
After uploading, open the repository's Actions tab. The workflow named "Build Android APK" runs on push to `main`. When it completes, download the `smart-shop-manager-apk` artifact.
