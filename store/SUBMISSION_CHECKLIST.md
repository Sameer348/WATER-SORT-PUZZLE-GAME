# iOS Submission Checklist — Prism Pour

Items marked ✅ are done in the repository. Items marked ☐ need your Apple Developer account
or a decision from you. No credentials are included or invented here.

## Project configuration
- ✅ Display name "Prism Pour"; version 1.0.0 (build 1) set in `pubspec.yaml`
- ☐ **Bundle ID**: currently the placeholder `com.yourcompany.prismpour`. Change it in
  Xcode → Runner → Signing & Capabilities (and in RunnerTests) to an ID you own. Then register
  that ID at developer.apple.com → Identifiers.
- ☐ **Team & signing**: in Xcode, choose your team and enable *Automatically manage signing*
- ✅ Deployment target iOS 15.0
- ✅ Portrait only; `UIRequiresFullScreen`
- ✅ `ITSAppUsesNonExemptEncryption = false` (the app uses no encryption)
- ✅ App category `public.app-category.puzzle-games`
- ✅ App icon: all `AppIcon.appiconset` sizes, opaque RGB, including 1024×1024 marketing
- ✅ Launch screen in theme colours, with the bottle logo
- ✅ `PrivacyInfo.xcprivacy` in the Runner target (no tracking, no collected data, UserDefaults CA92.1)
- ✅ No `NS*UsageDescription` keys and no permissions requested

## Quality gates (run before each upload)
```bash
flutter analyze
flutter test
flutter test integration_test/app_test.dart -d <simulator-id>
flutter build ios --release --no-codesign
```
- ☐ Play on at least one **physical iPhone** in profile mode (`flutter run --profile`).
  Check that frame times stay under 16 ms during pours and the victory confetti.
- ☐ Test with the silent switch on and off, and with music from another app playing (ambient session)
- ☐ Test VoiceOver on Home, Settings and Level select

## Archive & upload
1. `flutter build ipa --release`, or in Xcode: Product → Archive
2. Organizer → Distribute App → App Store Connect → Upload
3. Wait for processing, then add the build to the version in App Store Connect

## App Store Connect
- ☐ Create the app record (name, primary language, bundle ID, SKU)
- ☐ Paste the metadata from `store/APP_STORE_METADATA.md`
- ☐ Upload screenshots: iPhone 6.9" from `store/screenshots/iphone_6.9/`, iPad 13" from `store/screenshots/ipad_13/`
- ☐ App Privacy: "Data Not Collected"
- ☐ Age rating questionnaire: all "None" (expected 4+)
- ☐ Host `store/PRIVACY_POLICY.md` publicly and enter its URL; add a Support URL
- ☐ Price: Free; no in-app purchases
- ☐ Submit for review
