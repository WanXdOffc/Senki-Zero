# Naruto Senki — Godot 4 Edition

A fan-made, non-commercial **2D/2.5D side-scrolling Arena Brawler / MOBA** remake and continued development of **Naruto Senki** (originally built in Cocos2d-x), powered by **Godot 4.7** for **Windows Desktop** and **Android**.

---

## Current Features

- **5 Game Modes**:
  - **1 VS 1**, **3 VS 3** *(Classic)*, and **4 VS 4** — each supporting a **4-tier Difficulty System**:
    - *Easy (Genin)*: `0.75x` coin reward, slower AI (`0.35s` tick, 35% hesitation), `-20%` enemy HP/damage, `+25%` enemy cooldowns, max 1 gear, no Substitution Log.
    - *Normal (Chunin)*: `1x` coin reward, standard `15s` Frog waves, balanced AI & stats.
    - *Hard (Jonin)*: `1.5x` coin reward, fast AI (`0.06s` tick), `+20%` enemy HP, `+15%` damage, `-15%` cooldowns, tactical AI (`ai_y_align`, `ai_combo_chain`, `ai_smart_kite`, `ai_focus_low_hp`), instant gear buying, and `AIDirector` enabled for the enemy team (`3v3`/`4v4`).
    - *Hardcore (Kage)*: `2x` coin reward, hyper AI (`0.03s` tick), `+45%` enemy HP, `+30%` damage, `-30%` cooldowns, full tactical AI including Ougi dodging (`ai_dodge_ougi`), rotating battle BGM, Guardian defense, `SR`–`SSSR` ranks, and enemy `AIDirector` (`3v3`/`4v4`).
    - *Consistent Frog Waves*: Frog waves spawn at a uniform `15s` interval across all 4 difficulties so higher tiers emphasize smarter AI combat rather than minion spam.
  - **Deathmatch (4 VS 4)** — Randomized hero swap on every respawn; first team to 15 kills wins.
  - **Training Mode** — 1v1 practice arena with a collapsible **Training Panel** (`NO CD`, `SPEED`, `FULL CKR`, `MAX LV`, `+3000 COIN`, `HEAL / RESET`, and `DUMMY: IDLE / ATTACK`) without affecting saved coins or win records.
- **36 Playable Characters** with character-specific mechanics, permanent/temporary transformations (e.g., Sage/Rikudo Naruto, Immortal Sasuke, Nagato, Eight Gates Lee), summons (*Kuchiyose*), puppets (*Kugutsu*), and custom AI.
- **Combat & Progression**: Level 1–6 scaling, 2.5D hit/air-juggle physics, Chakra & Ougi Cut-In animations, 9-item **Gear Shop**, kill/streak announcer, minimap, and local save/ranking persistence.
- **Cross-Platform Controls**: Full keyboard bindings (`WASD`, `J/U/I/O/K/H/L`, `Esc`, `F11`) and mobile virtual joystick/buttons with an in-game **Control Layout Editor** and adjustable button scaling.

---

## Running & Building

### Requirements
- **Godot 4.7** (standard build; .NET is not required).
- Desktop uses the **Forward Plus** renderer; mobile uses **GL Compatibility**.

### Running Locally
Open the project folder in Godot and press **F5**, or run from a terminal:

```sh
godot --path . --editor     # open in the Godot editor
godot --path .              # run the game
```

The main scene is `res://scenes/start_menu.tscn`.

### Exporting
`export_presets.cfg` includes two presets (excluding `build/`, `tools/`, `addons/YATI/`, `.idea/`, `.git/`, and `*.md`):
- **Windows Desktop** (`x86_64`) → `build/windows/NarutoSenki.exe`
- **Android** (`armeabi-v7a` & `arm64-v8a`, package id `cy.narutosenki.game`) → `../NarutoSenkiCy.apk`

> **Android Signing Note**: No keystore is committed in this repository. Debug APKs work out of the box using Godot's auto-generated debug keystore; for release builds, configure your own keystore under *Editor → Export → Android*. If installing a locally signed APK over a previous build, uninstall the old app first to avoid `INSTALL_FAILED_UPDATE_INCOMPATIBLE`.

---

## Project Layout

```text
assets/              Atlases, SpriteFrames, audio, fonts, maps, unit data (.tres/.json)
scenes/              Lightweight .tscn roots (start menu, mode/hero select, load, battle, etc.)
scripts/
  battle/            Battle orchestrator, BattleContext, Gear Shop, Result Screen, unit/map loaders
    arena/           BattleSpawner (squads/towers/frogs/guardians) & BattleVfx (floating text/VFX/cut-in)
    heroes/          HeroBehavior Strategy base class & HeroRegistry for modular future heroes
    hud/             Modular HUD components (TrainingPanel, BattleMinimap, KillFeed)
    overrides/       Split per-character tables, Hero AI, Summon/Clone AI, and passive mechanics
    unit/            Split BattleCharacter modules (UnitAI, UnitCombat, UnitStats, UnitTimeline)
  data/              Save profile, audio manager, localization strings, static tables
  ui/                Menus, difficulty selector, pause/layout editor, screen transitions
tools/               Asset import pipeline & maintenance scripts (excluded from exports)
addons/YATI/         Tiled (.tmx) map importer editor plugin
```

For a deep-dive technical breakdown of the architecture and subsystems, see [PROJECT_OVERVIEW.md](./PROJECT_OVERVIEW.md).

---

## Development Roadmap

- [x] **Phase 1 — Mode Cleanup, 4-Tier Difficulty System & Training Mode**
  - Removed deprecated/unused modes (`all_vs_all`, `clone`, standalone `hardcore`).
  - Implemented a centralized **4-tier Difficulty System** (*Easy / Normal / Hard / Hardcore*) for `1v1`, `3v3`, and `4v4` scaling enemy AI reaction speed, stats, gear behavior, Frog intervals, coin multipliers, and enemy `AIDirector`.
  - Rebuilt HyperCore tools into a dedicated **Training Mode** with a collapsible practice panel.
  - Fixed AI skill-readiness combat point evaluation bug.
- [x] **Phase 2 — Modular Refactoring & Low-RAM Android Optimization**
  - Replaced hardcoded `/root/Battle` lookups with `BattleContext`, cleaned dummy placeholders from `battle.tscn`, added `UnitLoader.clear_cache()` & `AudioManager.clear_stream_cache()`, and wired the `"preload"` Pause setting to `AudioManager`.
  - Modularized `battle_character.gd` (`scripts/battle/unit/`), `battle_overrides.gd` (`scripts/battle/overrides/` + `scripts/battle/heroes/` `HeroBehavior`/`HeroRegistry`), `hud.gd` (`scripts/battle/hud/` + dirty-checked polling & 12 Hz minimap), and `battle.gd` (`scripts/battle/arena/`).
  - Replaced hardcoded Windows paths in `tools/` Python scripts with portable CLI/environment arguments.
- [ ] **Phase 3 — 2D Story Mode & Local Save Management**
  - Implement a 2D **Story Mode** featuring dialogue cutscenes, scripted battles, and character unlock progression.
  - Add local Save/Database management tools (Export, Import, and Reset save data).
- [ ] **Phase 4 — Roster Expansion & Asset Pipeline Upgrade**
  - Expand playable roster (unlocking Form/Guardian characters, updated asset import pipeline, and shader-based character variants).
- [ ] **Phase 5 — Long-Term Exploration**
  - Explore Online / LAN Multiplayer architecture and data synchronization.

---

## Changelog

See [CHANGELOG.md](./CHANGELOG.md) for a detailed history of changes and updates.

---

## Credits & Acknowledgments

- **Original Game Creators**:
  - **Zakume** — Original creator of *Naruto Senki* (Cocos2d-x).
  - **RE (Real-RE)** — Unofficial engine additions and *Naruto Senki V2* enhancements.
- **Godot Port & Third-Party Tools**:
  - **Cy** — Original Godot 4.7 port (*Cysenki* / `Naruto Senki — Godot 4 port`) and Cocos2d-x asset conversion pipeline (`tools/cocos_import/`).
  - **Roland Helmerichs** — Author of the **YATI** (`addons/YATI`, v1.7.1) Tiled map importer plugin for Godot.
- **Current Developer / Fork Maintainer**:
  - **WanXdOffc** — Continued development, codebase refactoring, Difficulty & Training Mode systems, upcoming Story Mode, and new features.

---

## Disclaimer

This is an independent, **non-commercial fan game** created strictly for educational and entertainment purposes. All characters, artwork, music, and designs belong to their respective owners — **Bandai Namco** and **Masashi Kishimoto**. No copyright infringement is intended.
