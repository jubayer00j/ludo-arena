# Ludo Arena

A fast, fair, ad-free Android Ludo game built with **Flutter + Flame**, crafted with a deep navy and gold arena aesthetic matching `assets/logo.png`.

---

## Features

### Core Gameplay
- **Standard 15×15 Ludo Board**: 52-cell main track, 8 safe cells (4 colored start squares + 4 golden star cells), 5-cell private home columns, and 4 corner yards.
- **Complete Official Rules**:
  - Roll `6` to deploy a token from yard to start square.
  - Extra turn on rolling `6`, capturing an opponent token, or bringing a token home.
  - **Three consecutive 6s** immediately cancels the turn and passes play.
  - **Exact roll required** to finish in the center home sanctuary.
  - Token capture on non-safe squares sends opponent tokens back to yard with burst particles & retreat animation.
- **Game Modes**:
  - **Play vs AI Bots**: 1 Human vs 1–3 smart AI bots (default 1 Human + 3 Bots).
  - **Pass & Play (Local Multiplayer)**: 2–4 humans on a single phone (or any custom mix of humans & bots).
  - **Quick Mode**: Fast-paced match where 1 token starts deployed and the first player to get **2 tokens home** wins.
- **Smart AI Bots (3 Difficulty Levels)**:
  - **Easy**: Casual play for relaxed matches.
  - **Medium**: Balanced heuristic play (captures, safe cells, home sprint).
  - **Hard**: Tactical threat & strike-zone analysis, high-value capture prioritization, danger escape, safe-square shelter, stalking, and race optimization.
- **Data-Driven 5–6 Player Ready Architecture**:
  - `BoardConfig` drives track geometry, slot colors, safe indices, home columns, and player counts — includes both `BoardConfig.standard4Player` and `BoardConfig.hexagonal6Player()` tested with the exact same `LudoEngine`.

### Verifiable Fair Dice
- **Cryptographic RNG**: Uses Dart/Android `Random.secure()` (OS CSPRNG) with zero rubber-banding or bot rigging.
- **Live Dice History & Fairness Panel**: Accessible at any moment during a match or on the victory podium, displaying the RNG algorithm badge, real-time 1–6 roll distribution histogram vs. expected 16.7%, and full chronological roll log.

### Design, Audio & Accessibility
- **Ludo-King-Grade Layout, Navy & Gold Identity**: Full-width bright 15×15 board with patterned corner yards, colored home-entry arrows, last-move highlights, and path-preview dots over a patterned navy-gold arena backdrop sampled from `assets/logo.png`.
- **Per-Player Corner Dice & Avatars**: Each corner hosts its own Player Avatar, Name, progress pips, and dedicated Dice that glows and pulses only on that player's turn. Tap any player row in Match Setup to customize name & avatar (persisted between sessions).
- **Map-Pin Tokens (Guti)**: 3D glossy map-pin tokens with white rim, pointed tail, gentle bounce halo when movable, side-by-side multi-token cell arrangement, cell-by-cell hop arcs, and spinning capture return flights.
- **In-Game Quick Chat & Bot Reactions**: Send localized quick phrases and funny emojis that pop up as speech bubbles above your avatar; bots react with emojis on captures, getting captured, and finishing tokens.
- **Studio Offline SFX & Music Loop**: Multi-layered wooden dice rattle, per-hop board ticks, capture punch, home chime, victory fanfare, chat pop, and a seamless ambient background music loop — with independent **SFX** and **Music** volume sliders in Settings and Pause.
- **Bilingual Offline Localization**: Instant switching between **English** and **বাংলা (Bangla)**.
- **Performance First**: Procedural vector Canvas rendering via Flame, low-memory audio pool, R8 code/resource shrinking, zero ads, and 100% offline play — tuned for 2GB RAM Android devices.

---

## Architecture

```text
lib/
├── engine/                 # Pure Dart rules & AI (zero Flutter/Flame dependencies; ready for online server reuse)
│   ├── models/             # BoardConfig, PlayerConfig, LudoToken, FairDiceRng, GameModeConfig, GameMove, GameEvent, GameState
│   ├── ai/ludo_ai.dart     # Easy / Medium / Hard tactical AI
│   └── ludo_engine.dart    # Immutable state-transition rules engine
├── game/                   # Flame rendering & animations
│   ├── ludo_flame_game.dart
│   └── components/         # BoardComponent, TokenComponent, BoardGeometry, Burst & Confetti effects
├── l10n/                   # English & Bangla strings
├── services/               # SettingsController, SoundService (offline WAV), HapticsService
├── theme/                  # Navy + Gold ArenaTheme
└── ui/                     # Splash, Home, Mode Select, Game, Settings, Dice, Fairness Sheet, Pause & Win dialogs
```

---

## Build & Run Instructions

### Prerequisites
- Flutter SDK (`stable`, Dart 3.10+)
- Android SDK (API 34+) and JDK 17

### Run Locally
```bash
flutter pub get
flutter test
flutter run
```

### Build Release APK
```bash
flutter build apk --release
```
The signed APK will be generated at:
```text
build/app/outputs/flutter-apk/app-release.apk
```

### Automated CI APK Builds
Every push to `main` triggers [`.github/workflows/build-apk.yml`](.github/workflows/build-apk.yml), which runs:
1. `flutter analyze`
2. `flutter test`
3. `flutter build apk --release`
4. Uploads `ludo-arena-release-apk` as a downloadable GitHub Actions artifact.
