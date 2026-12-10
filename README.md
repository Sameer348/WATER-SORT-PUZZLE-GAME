<p align="center">
  <img src="store/icon_256.png" width="128" alt="Prism Pour app icon">
</p>

<h1 align="center">Prism Pour — Water Sort Puzzle</h1>

<p align="center"><b>Sort the colours. Find your calm.</b><br>
An original, offline, ad-free colour-sorting puzzle game for iOS, built with Flutter.</p>

<p align="center">
  <img src="store/feature_graphic.png" width="100%" alt="Prism Pour feature graphic">
</p>

## Screenshots

### iPhone

| | | |
|:---:|:---:|:---:|
| <img src="store/screenshots/preview/iphone_01_gameplay.png" width="230"> | <img src="store/screenshots/preview/iphone_02_pour.png" width="230"> | <img src="store/screenshots/preview/iphone_03_hidden.png" width="230"> |
| <img src="store/screenshots/preview/iphone_04_victory.png" width="230"> | <img src="store/screenshots/preview/iphone_05_levels.png" width="230"> | <img src="store/screenshots/preview/iphone_06_home.png" width="230"> |

### iPad

| | |
|:---:|:---:|
| <img src="store/screenshots/preview/ipad_01_gameplay.png" width="340"> | <img src="store/screenshots/preview/ipad_02_pour.png" width="340"> |
| <img src="store/screenshots/preview/ipad_03_hidden.png" width="340"> | <img src="store/screenshots/preview/ipad_04_victory.png" width="340"> |
| <img src="store/screenshots/preview/ipad_05_levels.png" width="340"> | <img src="store/screenshots/preview/ipad_06_home.png" width="340"> |

Full-size App Store screenshots:
[`store/screenshots/iphone_6.9`](store/screenshots/iphone_6.9) (1320×2868, 6.9" iPhone) and
[`store/screenshots/ipad_13`](store/screenshots/ipad_13) (2064×2752, 13" iPad).

## Description

Prism Pour is a calm colour-sorting puzzle. Tap a bottle, tap another, and watch the liquid pour.
Sort every colour into its own bottle to clear the level.

- **1000 levels** across six tiers, from Beginner to Master. Every level is checked by a solver, so every puzzle can be solved.
- **Beautiful glass bottles** with realistic tilting, pouring streams, bubbles and splashes.
- **New twists** as you progress: hidden colours, mini vials, tinted bottles and move-limited challenges.
- **Free helpers**: undo, hints, an extra bottle, restart and assist. There are no purchases.
- **Stars**: earn up to three by solving in fewer moves.
- **Comfort**: relaxing music and sound effects, haptics, reduced-motion mode and colour symbols for colour-blind players.
- **Offline**: plays without an internet connection.

All artwork is drawn in code with `CustomPainter`, and all sounds and music are synthesised by a script in
this repository. No art, audio, branding or code from other games is used.

## Privacy

No ads · No tracking or analytics · No account or sign-in · No permissions · No data leaves your device.

- Privacy policy: [`store/PRIVACY_POLICY.md`](store/PRIVACY_POLICY.md)
- Dependency & privacy audit: [`PRIVACY_AUDIT.md`](PRIVACY_AUDIT.md)

## Store material

| File | What it is |
|---|---|
| [`store/icon_1024.png`](store/icon_1024.png) | App icon, 1024×1024 |
| [`store/feature_graphic.png`](store/feature_graphic.png) | Feature graphic, 1024×500 |
| [`store/screenshots/iphone_6.9`](store/screenshots/iphone_6.9) | App Store screenshots, iPhone 6.9" (1320×2868) |
| [`store/screenshots/ipad_13`](store/screenshots/ipad_13) | App Store screenshots, iPad 13" (2064×2752) |
| [`store/APP_STORE_METADATA.md`](store/APP_STORE_METADATA.md) | Name, subtitle, description, keywords, age rating |
| [`store/PRIVACY_POLICY.md`](store/PRIVACY_POLICY.md) | Privacy policy |
| [`store/SUBMISSION_CHECKLIST.md`](store/SUBMISSION_CHECKLIST.md) | iOS submission checklist |

## Requirements

- Flutter 3.47+ / Dart 3.13+ (developed with Flutter 3.47.0)
- Xcode 26+ for iOS builds (developed with Xcode 27.0), iOS 15.0 minimum

## Running

```bash
flutter pub get
flutter run
```

## Tests

```bash
flutter analyze
flutter test
flutter test integration_test/app_test.dart -d <simulator-id>
```

## Project layout

```
lib/
  game/          pure Dart: models, rules engine, session, solver, level generator
  rendering/     bottle geometry, liquid/glass/shadow/particle painters, board layout
  animations/    pour animation (lift → move → tilt → stream → settle → return), victory
  features/      splash, home, level select, gameplay, pause, victory, settings, privacy
  storage/       local key-value storage, progress & settings repositories
  audio/         local audio manager (bundled assets only)
  core/          theme, palette, widgets, haptics, constants
tool/            level/audio generators, frame & icon renderers, iOS asset installer
assets/levels/   levels.json (generated, solver-validated)
assets/audio/    synthesised .wav effects + music.m4a
store/           App Store metadata, screenshots, privacy policy, checklist
```

## Regenerating content

```bash
# 1000 levels -> assets/levels/levels.json (deterministic, ~2 s)
dart run tool/generate_levels.dart

# Sound effects + music -> assets/audio/
dart run tool/generate_audio.dart
afconvert -f m4af -d aac -b 48000 assets/audio/music.wav assets/audio/music.m4a && rm assets/audio/music.wav

# App icon + launch image -> build/brand, build/assets, then install into the Xcode project
flutter test tool/render_brand_test.dart
flutter test tool/render_assets_test.dart
python3 tool/install_ios_assets.py

# Store graphics: icon, feature graphic, captioned iPhone + iPad screenshots.
# Needs raw simulator captures in build/raw_screenshots (iPhone) and build/raw_ipad (iPad).
python3 tool/compose_store_assets.py

# Debug renders of the pour animation -> build/frames
flutter test tool/render_frames_test.dart
```

See `PROJECT_STATUS.md` for the phase report and known limitations,
`PRIVACY_AUDIT.md` for the dependency/privacy audit and `store/` for release material.

## About me

Hi, I'm **Sameer**, an independent developer who makes calm, privacy-friendly mobile games.
Prism Pour is built with Flutter, with no ads and no tracking.

- GitHub: [@Sameer348](https://github.com/Sameer348)

## License

© Sameer. All rights reserved.
