# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

---

## [Unreleased]

### Phase 2 Update — Modular Architecture & Low-RAM Optimization (2026-12-31)

#### Added
- **`BattleContext`** (`scripts/battle/battle_context.gd`): Lightweight static reference holder (`current_battle`, `current_hud`, `player()`) replacing fragile `/root/Battle` absolute node paths across battle scripts.
- **Modular `BattleCharacter` subsystems** (`scripts/battle/unit/`):
  - `unit_ai.gd` (`UnitAI`): AI throttling, Frog/Mon/Hero AI, `AIDirector` integration, gear/ramen AI, and 4-tier tactical behaviors.
  - `unit_combat.gd` (`UnitCombat`): Hitbox overlap, projectile processing, damage calculation, hit reactions/CC, mind control, buffs/DoTs, and kill rewards.
  - `unit_stats.gd` (`UnitStats`): Stat parsing, Level 1–6 progression, difficulty scaling, timers/cooldowns, Gear Shop effects, and HP bar/avatar syncing.
  - `unit_timeline.gd` (`UnitTimeline`): Frame-event animation timeline playback, action changes/resumes, and `command*` handlers.
- **Modular `BattleOverrides` & Hero Extension Framework** (`scripts/battle/overrides/`, `scripts/battle/heroes/`):
  - `override_tables.gd` (`OverrideTables`), `override_hero_ai.gd` (`OverrideHeroAI`), `override_summon_ai.gd` (`OverrideSummonAI`), and `override_mechanics.gd` (`OverrideMechanics`).
  - `hero_behavior.gd` (`HeroBehavior`) Strategy base class and `hero_registry.gd` (`HeroRegistry`) wired into `BattleOverrides` for clean future hero additions.
- **Modular HUD components** (`scripts/battle/hud/`):
  - `training_panel.gd` (`TrainingPanel`), instantiated only in Training Mode.
  - `battle_minimap.gd` (`BattleMinimap`), throttled to 12 Hz updates to reduce per-frame overhead on mobile.
  - `kill_feed.gd` (`KillFeed`), encapsulating kill banner queueing, kill streak animations, and announcer audio.
- **Modular Battle Arena subsystems** (`scripts/battle/arena/`):
  - `battle_spawner.gd` (`BattleSpawner`): Squad/hero spawning, towers, Guardians, Frog waves, and Frog tier escalation.
  - `battle_vfx.gd` (`BattleVfx`): Floating damage/heal/coin text, arena VFX spawning, and Ougi Cut-In orchestration.
- **Memory Management**: Added `UnitLoader.clear_cache()` and `AudioManager.clear_stream_cache()`, triggered on `Battle._exit_tree()` to prevent RAM accumulation across matches on 4 GB Android devices.

#### Changed
- Slimmed `battle_character.gd` (4,392 → 1,579 lines), `battle_overrides.gd` (4,909 → 305 lines), `hud.gd` (1,313 → 951 lines), and `battle.gd` (1,069 → 620 lines) into thin orchestrator facades preserving full backwards compatibility.
- Connected `AudioManager.preload_group()` to the `"preload"` setting stored in `SaveGame` (toggled from `PauseLayer`).
- Added dirty-check caching to `BattleHUD` status/cooldown/lock labels to avoid redundant UI text updates every frame.
- Removed static placeholder nodes (`MapFloor/Tree/Tower`, dummy `Player`/`Enemy` Kakashi) from `scenes/battle.tscn` and dead `HUD/Status` lookups from `battle.gd`, unifying dynamic hero spawning.
- Parameterized all `tools/` Python scripts (`tools/audit_animation_timing.py`, `tools/make_long_map.py`, and `tools/cocos_import/*.py`) with `argparse` CLI flags (`--godot`, `--cocos` / `--src-dir`), environment variables (`NARUTO_SENKI_GODOT`, `NARUTO_SENKI_COCOS`), and repo-relative defaults instead of hardcoded Windows paths.

#### Fixed
- Added freed-instance guards (`_valid_node()` / `is_instance_valid()`) on unit reference reads (`main_target`, `master_unit`, `slayer`, `sticker`, `monster_array`, `_hp_bar`) across `unit/`, `overrides/`, `battle_character.gd`, and `battle.gd` to prevent `Trying to assign invalid previously freed instance` runtime crashes when units die and are freed.
- Fixed missing `parent="."` on `MapLayer` in `scenes/battle.tscn`.

---

### Phase 1 Update — Mode Cleanup, Difficulty System & Training Mode (2026-12-31)

#### Added
- **Training Mode** (`training` in `GameModes`):
  - Dedicated 1v1 practice arena where Player and Dummy spawn face-to-face in mid-lane.
  - Disabled Frog waves and Guardian spawns by default, with fast 1.0s respawn.
  - Guarded match-end triggers (`_check_towers`, `_on_died`, `_end_match`) so Training Mode runs indefinitely and never calls `SaveGame.record_match()` (preventing coin/win farming).
- **Collapsible Training Panel** in `BattleHUD` (`scripts/battle/hud.gd`), shown only in Training Mode, featuring 7 controls:
  - `NO CD` (toggle zero cooldown for skills, Ougi, items, and active gears)
  - `SPEED` (toggle increased hero movement speed)
  - `FULL CKR` (instantly maxes `ckr` and `ckr2`)
  - `MAX LV` (instantly levels the player to Level 6 with full HP)
  - `+3000 COIN` (adds 3,000 coins for immediate Gear Shop testing)
  - `HEAL / RESET` (restores full HP, clears active CC/DoT debuffs, and revives dead units)
  - `DUMMY: IDLE / ATTACK` (toggles enemy AI between passive combo dummy and active combat)
- **4-Tier Difficulty System**:
  - Added centralized `DIFFICULTIES` table (`easy` / Genin, `normal` / Chunin, `hard` / Jonin, `hardcore` / Kage) in `GameModes` (`scripts/battle/game_modes.gd`) and `GameConfig.get_difficulty_config()`.
  - Updated the `mode_select.gd` difficulty overlay to display 4 clean tier buttons (`Easy`, `Normal`, `Hard`, `Hardcore`).
  - Applied difficulty scaling exclusively to enemy AI heroes in `1v1`, `3v3`, and `4v4` (HP & level-up HP, damage, skill cooldowns, chakra gain, AI tick rate, hesitation, Ougi chance, Ramen threshold, and instant/aggressive gear logic).
  - Upgraded Hard/Hardcore tactical AI behaviors (`ai_y_align`, `ai_combo_chain`, `ai_smart_kite`, `ai_focus_low_hp`, and Hardcore `ai_dodge_ougi`) while keeping Frog wave intervals consistent (`15.0s`) across all difficulty levels.
  - Enabled `AIDirector` for the enemy team on `hard` and `hardcore` in `3v3`/`4v4`, and applied `coin_mult` (`0.75x`, `1x`, `1.5x`, `2x`) to match rewards in `SaveGame.record_match()` with difficulty labels shown in `Select`, `PauseLayer`, and `ResultScreen`.
- Added comprehensive technical documentation in `PROJECT_OVERVIEW.md`.

#### Changed
- Repurposed **Hardcore** from a standalone mode into the highest tier of the 4-level Difficulty System for `1v1`, `3v3`, and `4v4`:
  - Keeps Frog wave intervals uniform at `15.0s` across all difficulties while focusing Hard/Hardcore challenge on smarter AI combat and stat scaling.
  - Enables rotating battle BGM playlist (`_hardcore_playlist`), Hardcore score/rank calculation, Guardian defense, and `2x` coin rewards.
  - Enables `AIDirector` (`directors_enabled = true`) for coordinated enemy team AI in Hard and Hardcore `3v3`/`4v4`.
- Rebuilt the `mode_select.gd` card layout to display the 5 active modes (`1v1`, `3v3`, `4v4`, `deathmatch`, `training`).
- Replaced HyperCore cheat properties/methods in `battle.gd` and `battle_character.gd` with Training Mode equivalents (`training_no_cd`, `training_speed`, `training_dummy_attack`, `apply_training_speed`).
- Changed `BattleCharacter._is_hardcore_game()` fallback default from `true` to `false` to match `"normal"` default difficulty.

#### Removed
- Removed standalone `hardcore` (HyperCore), `clone`, and `all_vs_all` (36 vs 36) modes from `GameModes.MODES`.
- Cleaned up all dead branches, constants, and helper functions tied to the removed modes across `mode_select.gd`, `select_layer.gd`, `battle.gd`, `battle_character.gd`, `hud.gd`, and `result_screen.gd`.

#### Fixed
- Fixed AI combat-point evaluation bug in `BattleCharacter._combat_point_contribution()` where `_can[2]` was checked twice instead of checking `_can[3]` for Skill 3 readiness.
- Fixed GDScript type-inference parser error on `is_hc` in `load_layer.gd` and added safe `as StyleBoxFlat` casting in `hud.gd`.

---

## [Base Godot Port] - 2026-12-04

### Added
- Initial **Godot 4.7** port of *Naruto Senki* (Cocos2d-x V2 / Cysenki) by **Cy**.
- Full roster of 36 playable heroes, 11 forms/Paths, clones, summons (*Kuchiyose*), puppets (*Kugutsu*), Guardians (*Han*, *Roshi*), Frogs, and Towers.
- Core 2.5D combat engine, state machine, timeline frame/event interpreter, Ougi Cut-In system, Gear Shop (9 gears), and per-character overrides.
- Tiled (`.tmx`) map support via **YATI v1.7.1** with pre-composited PNG/JSON fallback (`MapLoader`) and Cocos2d-x asset conversion scripts (`tools/cocos_import/`).
- Audio management (`AudioManager`), encrypted local save/ranking system (`SaveGame`), keyboard + touch controls with HUD `LayoutEditor`, and Windows/Android export presets.
