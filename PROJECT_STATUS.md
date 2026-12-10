# Project Status — Prism Pour 1.0.0

Last updated: 2026-12-10 · Flutter 3.47.0 / Dart 3.13 · Xcode 27.0

## Verification summary (latest run)

| Check | Result |
|---|---|
| `flutter analyze` | No issues found |
| `flutter test` | **74 / 74 passed** (rules, engine, levels, storage, widgets, performance) |
| Integration test (`integration_test/app_test.dart`, iPhone 17 Pro simulator) | Passed |
| `flutter build ios --release --no-codesign` | Succeeded, Runner.app 18.8 MB |
| Manual simulator pass | Splash, Home, Level select, Gameplay, pour, hint, hidden level + assist, Pause, Settings, Privacy checked by screenshot |

## Tablet support
On screens whose shortest side is at least 700 pt, the whole UI is laid out at a smaller logical size
and scaled up uniformly, by up to 1.4× (`TabletScale` in `lib/app.dart`). The home column is also wider.
This was checked on the iPad Pro 13" simulator.

## Phases

| # | Phase | Status | Main files |
|---|---|---|---|
| 1 | Architecture & models | Done | `lib/game/models/*` |
| 2 | Rules engine & game session (undo, restart, extra bottle, assist, move limits) | Done | `lib/game/engine/*` |
| 3 | Solver & level generator (reverse scramble, validation, dedupe, trivial filter) | Done | `lib/game/algorithms/solver.dart`, `lib/game/generators/*`, `tool/generate_levels.dart` |
| 4 | 1000 levels, 6 tiers, hidden / special / challenge modes | Done | `assets/levels/levels.json` |
| 5 | Rendering: bottle, liquid, surface, glass reflection, shadow, bubble, particle painters | Done | `lib/rendering/*` |
| 6 | Pour animation: lift → move → tilt → stream → level change → settle → return | Done | `lib/animations/*`, `lib/features/gameplay/board_controller.dart` |
| 7 | Screens: splash, home, levels, gameplay, pause, complete, settings, privacy | Done | `lib/features/*` |
| 8 | Audio, haptics, persistence, reduced motion, colour symbols | Done | `lib/audio`, `lib/storage`, `tool/generate_audio.dart` |
| 9 | Privacy audit & iOS configuration | Done | `PRIVACY_AUDIT.md`, `ios/Runner/Info.plist`, `ios/Runner/PrivacyInfo.xcprivacy` |
| 10 | Release preparation: icon, launch screen, screenshots, metadata, policy, checklist | Done (account steps remain, see below) | `store/*`, `ios/Runner/Assets.xcassets` |

## Level set facts (from the last `tool/generate_levels.dart` run)

- 1000 levels generated in about 2 s. Every level is replayed through its stored solution in `test/level_generator_test.dart`.
- Average solution length per tier (Beginner → Master): 8.7 / 15 / 20.6 / 25.8 / 30.4 / 34.2 moves
- Colour counts range from 2–4 (Beginner) to 10–12 (Master). Capacity-5 bottles appear in Expert and Master.
- 243 hidden-colour levels, 138 special-bottle levels, 40 move-limited challenge levels
- The generator rejected 1 unsolved and 14 trivial candidates, used 0 random-deal fallbacks, and produced 0 duplicates.

## Honest limitations / remaining work

1. **60 FPS has not been measured on hardware.** The rendering path is designed for it: one repaint per board,
   a ticker that runs only while animating, and pooled particles. The performance tests also check build
   and update times. Real frame timing still has to be profiled on a physical iPhone in profile mode.
2. **Only levels 1–5 are hand-made.** Levels 6–1000 are procedurally generated and solver-checked. "Milestone"
   levels (every 100th, plus 250 and 750) are the best of four generated candidates, not hand-designed.
3. **The difficulty curve comes from metrics** (colour count, capacity and solution length). No playtesters
   have checked it.
4. **The Hint solver** (120k-node budget, in a background isolate) almost always finds a move, but it may
   report "no hint" on very tangled Master boards.
5. **Account-dependent steps are not done**, and no credentials are included or invented: bundle ID
   (placeholder `com.yourcompany.prismpour`), signing team, App Store Connect record, hosted privacy policy URL,
   support URL and iPad screenshots (or switching to iPhone-only). See `store/SUBMISSION_CHECKLIST.md`.
6. **Accessibility has only been checked partly.** There are semantics labels on controls and level tiles,
   but a full VoiceOver pass on a device is still to do. The puzzle board is visual by nature; colour
   symbols help colour-blind players.
7. **The music is a synthesised 27 s loop.** It is functional and calm, but a composer could improve it.

## Removed / not included (by design)
No ads, analytics, tracking, crash reporting, Firebase, accounts, network access, cloud sync,
remote config, in-app purchases or permissions. See `PRIVACY_AUDIT.md`.
