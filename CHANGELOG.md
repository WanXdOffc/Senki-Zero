# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

---

## [Unreleased]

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
- Repurposed **Hardcore** from a standalone mode into a selectable difficulty for `1v1`, `3v3`, and `4v4`:
  - Uses faster `7.5s` Frog wave intervals (vs `15.0s` in Normal).
  - Enables rotating battle BGM playlist (`_hardcore_playlist`), Hardcore score/rank calculation, and Hardcore coin rewards.
  - Enables `AIDirector` (`directors_enabled = true`) for coordinated team AI in Hardcore `3v3` and `4v4`.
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
