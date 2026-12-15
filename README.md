# EchoSpot
Discover the stories behind places. A Flutter app with Firebase and OpenStreetMap.

## Features
Email login, real places in Alexandria (Overpass API), search and category filter,
Mystery Spot, stories with photos (real time), favorites, profile.

## Setup
1. `flutter create --org com.alexu --platforms=android echospot`, then copy these files into it.
2. `flutter pub add firebase_core firebase_auth cloud_firestore firebase_storage provider http image_picker`
3. Create a Firebase project. Enable Authentication (Email/Password), Firestore and
   Storage (Storage needs the Blaze plan).
4. Install and configure:
   - `npm install -g firebase-tools`
   - `firebase login`
   - `dart pub global activate flutterfire_cli`
   - `flutterfire configure`
5. Paste `firestore.rules` and `storage.rules` into the Rules tabs in the console and publish.
6. In `android/app/src/main/AndroidManifest.xml`, add above `<application`:
   `<uses-permission android:name="android.permission.INTERNET"/>`
7. `flutter analyze`, `flutter test`, `flutter run`

## Release APK
`flutter build apk --release`
Output: `build/app/outputs/flutter-apk/app-release.apk` (debug-signed by default).
Share it through Google Drive or GitHub Releases.

## Before pushing to GitHub
Never commit service-account keys, `key.properties` or `*.jks` files. Add them to `.gitignore`.

Map data © OpenStreetMap contributors.
