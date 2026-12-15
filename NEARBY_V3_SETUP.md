# EchoSpot – Nearby V3 (patch for Geoapify + Bonus updates)

Apply this ZIP at the root of the existing Flutter project (the folder containing `pubspec.yaml`). Do not replace the whole project or its Firebase config. Back up your project first. The existing chat, profile, favorites and trip planner files are untouched. The details screen keeps all existing actions and adds Wikipedia links.

1. Extract the ZIP into the existing root with overwrite enabled.
2. `flutter pub add shared_preferences` (keep your existing url_launcher, geolocator, Firebase and http packages).
3. Copy the full updated `firestore.rules` to the Firebase console, publish and verify. Existing collections and documents are retained. The new `communityPlaces` collection is created by the first successful post; no manual creation is required.
4. `flutter analyze` (informational lints may remain). `flutter test test/nearby_v3_test.dart` tests the Geoapify model mapping.
5. In the same PowerShell session where your Geoapify key was set, check `$key.Length` (expected 32 for your key). Build with `flutter build apk --release --no-tree-shake-icons "--dart-define=GEOAPIFY_API_KEY=$key"`. You may additionally pass `--dart-define=WIKIMEDIA_CONTACT=YOUR_PUBLIC_PROJECT_URL_OR_CONTACT_EMAIL` (replace with real developer contact; Wikimedia asks API clients to identify themselves).
6. Install the new APK. Do not commit the key to GitHub. A key embedded in an APK is extractable; use a separate restricted/low-quota key for the demo and a server-side proxy if distributing a public production app.

## Test plan (not yet executed on Flutter)
- Choose `كفر الدوار` or `Kafr Eldawar`: both resolve to the same fixed approximate city center (31.13379, 30.12969). Try Alexandria and Cairo in Arabic and English. Manual city search is Egypt-only; GPS can select elsewhere. General cities are resolved by Geoapify rather than Android geocoding; first result must be in Egypt and is shown with its formatted label and rounded coordinates.
- Select All, Restaurant, Cafe, Park, Historical, Attraction, Wikipedia, Community; change radius; search and retry. Results are sorted by straight-line distance, not road distance. Restaurants include food venues (cafes/fast food); the separate Cafe filter uses source category metadata. Wikipedia articles are not classified as historical without evidence.
- Confirm Wikipedia entries open their actual article; source links and attribution remain visible. Arabic and English articles are independent records and may overlap.
- Add a real public place while signed in: enter name, category, public address, coordinates (GPS only if physically there), confirm sharing. Check it appears in Community when inside your chosen radius; verify on a second account after refresh. Never publish a home/private address. Community content is unverified; owner can delete through backend rules but no delete UI is included. The small-demo community query is capped at 300 latitude-band documents and filtered by true distance on-device; a production app should use indexed geospatial search and moderation. Offline writes may remain pending if publishing times out.
- Cache: load a location online, disable internet, refresh the same approximate area/radius, verify source failure notice and cached results. The cache stores up to 18 source-specific entries (roughly 9 area/radius combinations); only Geoapify/Wikipedia are cached by this patch, and only previously fetched results, not a complete offline database. Last manually selected city can be resolved locally if entered the same way. New area searches still need connectivity or GPS and previously cached data. Community requires network. No automatic cache for exact GPS; keys use approximate coordinate cells, so movement across cells may miss cache.
- Recheck favorites, chat, read receipts, story creation, profile and trip planner. Firestore security rules need emulator/integration testing before production use. No Firebase Storage upgrade is performed.

## Sources
Geoapify Places API https://apidocs.geoapify.com/docs/places/
Geoapify Geocoding https://apidocs.geoapify.com/docs/geocoding/forward-geocoding/
Wikipedia Geosearch https://www.mediawiki.org/wiki/API:Geosearch

This is a source patch, not a tested APK. Places data completeness depends on the providers and community contributions; no fabricated venues are included. The two Geoapify category groups are capped at 100 records each; Wikipedia is capped at 50 per language; the UI shows the closest 50 matching records. Geoapify and Wikipedia use rounded search coordinates and have independent timeouts. Results may be incomplete, and providers may fail. No server, account or billing plan is changed.
