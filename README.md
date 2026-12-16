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
  - **Play vs Computer**: 1 Human vs 3 strong AI bots (always playing at peak tactical strength — no difficulty tiers).
  - **Team Mode (2v2)**: Opposite corners partner (Red + Yellow vs Green + Blue); teammates cannot capture each other, share cells safely, and a finished partner keeps playing with their teammate's remaining tokens until both finish. Works with any mix of humans & bots.
  - **Pass & Play (Local Multiplayer)**: 2–4 humans on a single phone (or any custom mix of humans & bots).
  - **Quick Mode**: Fast-paced match where 1 token starts deployed and the first player to get **2 tokens home** wins.
  - **Snakes & Ladders (10×10)**: Full separate classic mode for 2–4 players (humans/bots) with procedural ladders, wavy snakes, exact roll to reach 100, map-pin tokens, per-player dice, chat/emojis, and sounds.
- **Strong Tactical AI**: Evaluates captures weighted by victim progress, strike-zone threats, danger escapes, safe-square shelter, stalking, home sprints, and teammate awareness in 2v2 — without ever influencing dice rolls.
- **Data-Driven 5–6 Player Ready Architecture**:
  - `BoardConfig` drives track geometry, slot colors, safe indices, home columns, and player counts — includes both `BoardConfig.standard4Player` and `BoardConfig.hexagonal6Player()` tested with the exact same `LudoEngine`.

### Verifiable Fair Dice
- **Exact 1/6 Cryptographic RNG**: Uses Dart/Android `Random.secure()` (OS CSPRNG) equally for humans and bots — zero rubber-banding, zero bot rigging.
- **Live Fairness Verification Panel**: Accessible during any Ludo or Snakes & Ladders match (and on the victory podium), showing the RNG badge, overall 1–6 distribution histogram, a **per-player 1–6 face count breakdown table**, and the full chronological roll log.

### Design, Audio & Accessibility
- **Premium Navy & Gold Identity**: Animated starlight Home screen, glossy metallic gold buttons, smooth fade-slide transitions, and full-width bright boards framed in brushed metallic gold trim with corner rivets matching `assets/logo.png`.
- **One-Tap Move & Clear Highlights**: Simultaneous destination preview dots appear as soon as you roll; movable pins bounce strongly with a dual golden halo and scale-up while non-movable pins dim, and a **single tap** executes the move immediately.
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
