# EchoSpot — Bonus update

Apply on top of EchoSpot-Geoapify-Update.zip. This patch does not replace main.dart,
Firebase Android config, GPS/Geoapify provider or places service, or Android Gradle files.
It uses existing packages (cloud_firestore, firebase_auth, firebase_storage, geolocator,
provider, image_picker, url_launcher). No additional dependencies are intended.

1. Back up the current project. Expand the ZIP into the project root.
2. In the correct Firebase project, open Firestore Database > Rules. Copy the entire
   new local firestore.rules file into the console and click Publish. Do not use test mode.
   The rules assume the original users/stories/favorites schema in echospot_ready.zip;
   review any local customizations before replacing the deployed rules.
3. flutter analyze; fix any errors before building. Flutter SDK was not available in
   the patch authoring environment, so compilation and Firebase emulator/device tests remain required.
4. Build only after analysis: flutter build apk --release --no-tree-shake-icons "--dart-define=GEOAPIFY_API_KEY=$key"
   where $key is the existing PowerShell variable containing the user's Geoapify key.
   Do not commit the key or publish an APK with a private unrestricted key; dart-define values
   can be extracted from an APK. For a public release use appropriate provider-approved
   restrictions or a server-side proxy. The patch includes no credentials.

## Test checklist (not performed)
- Log in on two Android devices with two different test accounts. Discover using GPS;
  choose a city; test Geoapify results and retry.
- Tap a place's heart. Check Favorites tab and profile counts. Remove it; verify the other
  user's favorites remain private. Save two or more locations and test Trip Planner.
- In Chat, send text from account A; confirm account B receives it live. B taps Mark read;
  A sees Read by 1. Place discussion is a separate group room, accessible to signed-in users.
- Disconnect internet after data was loaded. Check cached favorites/messages and pending
  changes. Reconnect and verify sync. No new Geoapify places can be fetched offline.
- Publish a text echo and check it in both Details and My stories; delete own story.
  Photo upload is disabled by default because current Firebase Storage is unavailable on
  the Spark plan. Enable only after Storage and its rules are configured, by adding
  --dart-define=ECHO_ENABLE_PHOTOS=true to the build command.
- Verify unauthenticated reads are denied; users cannot edit others' favorites/messages,
  spoof sender UID or change another user's read receipt. Rules need emulator testing.
- Trip Planner uses nearest-neighbor ordering, not optimal routing; distance is straight-line
  between stops, not road length. Open individual stops in external Maps.

Not included: video calls, on-device ML, Cloud Functions, FCM, private direct messages,
media chat, content moderation, or a persistent offline Geoapify dataset. The demo chat is
public to signed-in accounts; use test data. Chat shows the last 100 messages; up to 500
read receipts per message. Cached Firestore data can be stale; not appropriate for shared
untrusted devices. No guarantee of bonus marks.
