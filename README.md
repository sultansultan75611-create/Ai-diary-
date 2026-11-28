# AI Diary — Flutter starter project

A beginner-friendly Android journaling app with a premium dark theme.

## Included
- Create and edit journal entries
- Mood selection
- Daily reflection prompt
- Search entries
- Delete entries
- Local persistence using SharedPreferences

## Important privacy note
This is a learning/MVP starter. SharedPreferences is not encrypted storage.
Do not use it for highly sensitive/private content yet. Before a public release,
replace it with encrypted local storage, add app-lock/biometric protection,
and test backup/data deletion behavior.

## Requirements
- Flutter SDK (stable)
- Android Studio or VS Code
- Android SDK / emulator, or an Android phone with USB debugging enabled

## Run
1. Extract this ZIP.
2. Open a terminal in the `ai_diary` folder.
3. Run:
   ```bash
   flutter pub get
   flutter run
   ```

## Build APK
Run:
```bash
flutter build apk --release
```
APK output:
`build/app/outputs/flutter-apk/app-release.apk`

## Android phone workflow
You can edit files using a code editor app, but building Flutter APKs is easiest
with a computer or a cloud build environment. Do not publish an APK until you
have tested it on real devices.

## Next development phases
1. Encrypted local database and app lock
2. Voice notes and speech-to-text
3. Export/import and user-controlled backups
4. Secure AI backend (never embed a private API key in the APK)
5. Accessibility, localization, and release testing
