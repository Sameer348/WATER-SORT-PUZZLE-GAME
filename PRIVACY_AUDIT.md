# Privacy & Security Audit — Prism Pour 1.0.0

Audit date: 2026-12-10. Method: we read the app source, `pubspec.yaml` and
`pubspec.lock`, the iOS Pods, and `Info.plist`, and searched the code with grep.
This covers the code in this repository at that date. Re-run the checks in
section 6 after any dependency change.

## 1. Runtime dependencies

| Package | Purpose | Network? | Identifiers? | Notes |
|---|---|---|---|---|
| `shared_preferences` 2.5.x (`shared_preferences_foundation` on iOS) | Stores progress & settings in `NSUserDefaults` | No | No | Ships its own privacy manifest (UserDefaults, reason 1C8F.1) |
| `audioplayers` 6.x (`audioplayers_darwin` on iOS) | Plays bundled sound/music | **Not on iOS** (see below) | No | No privacy manifest of its own; uses AVFoundation only |
| ↳ `http` (transitive) | — | Used only on **web** (`kIsWeb` branch in `AudioCache.fetchToMemory`) | — | Not reached on iOS; the app only uses `AssetSource` |
| ↳ `uuid` (transitive) | Random internal player IDs | No | **Not device identifiers**: random v4 IDs held in memory | |
| ↳ `path_provider`, `synchronized` (transitive) | Copies bundled assets to the app's temp directory | No | No | |
| Flutter engine | UI | No | No | |

Dev-only (not in the release app): `flutter_test`, `integration_test`, `flutter_lints`.
The `integration_test` pod is linked only into debug/test builds through the Flutter tool.

**Not present:** Google AdMob, Unity Ads, Meta Ads, the Facebook SDK, Firebase (any
product), Google Analytics, AppsFlyer, Adjust, or any other ads, analytics,
crash-reporting or telemetry SDK. There is no backend, cloud sync, remote config or external API.

## 2. Data stored (on device only)

| Key (NSUserDefaults, `flutter.` prefix) | Content |
|---|---|
| `progress.unlocked` | Highest unlocked level (int) |
| `progress.stars` | Star rating per level (digit string) |
| `progress.current` | Last selected level (int) |
| `progress.session` | The unfinished board state, history and booster flags |
| `settings.*` | music / sound / haptics / reducedMotion / symbols (bool) |

None of this is personal data. None of it is transmitted. It is deleted when the app is deleted,
and **Settings → Reset progress** (with a confirmation dialog) clears the progress keys.

## 3. Data collected

We collect none: no name, email, phone, location, contacts, photos, device identifiers,
usage analytics or behavioural data. The app has no registration, login or accounts.

## 4. Permissions

`Info.plist` has no `NS*UsageDescription` keys, so the app cannot request camera,
microphone, location, contacts, photos or App Tracking Transparency. There are no background
modes and no entitlements file. The audio session uses the *ambient* category, so it respects
the silent switch and mixes with other audio. It does not need the microphone.

## 5. Privacy manifest

`ios/Runner/PrivacyInfo.xcprivacy` is added to the Runner target:
- `NSPrivacyTracking` = false, no tracking domains
- `NSPrivacyCollectedDataTypes` = empty
- `NSPrivacyAccessedAPICategoryUserDefaults`, reason `CA92.1` (app-only access)

## 6. How to re-verify

```bash
# No network / ads / analytics code in the app
grep -rniE "http|socket|firebase|admob|analytics|tracking|idfa|advertis" lib/ | grep -v privacy

# Dependency tree
flutter pub deps --no-dev --style=compact

# iOS pods actually linked
grep -A20 "^PODS:" ios/Podfile.lock

# No permission strings
grep -n "UsageDescription" ios/Runner/Info.plist
```

At audit time, the first command returned only user-facing privacy copy. The pods were
`audioplayers_darwin`, `Flutter`, `integration_test` (debug only) and
`shared_preferences_foundation`.

## 7. App Store "App Privacy" answers

- Data collection: **No, we do not collect data from this app.**
- Tracking: **No.**

This answer is accurate for the code audited above. If you add any SDK later, redo this audit.
