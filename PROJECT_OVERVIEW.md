# Project Overview — Naruto Senki (Godot 4 Port)

Dokumentasi teknis komprehensif berdasarkan kondisi aktual codebase proyek `naruto-senki-godot` (setelah selesai **Tahap 1** dan **Tahap 2A–2D**).

---

## 1. Ringkasan Proyek & Tech Stack

- **Nama & Versi Proyek**: `"Naruto senki"` (`config/version="2.1"` di `project.godot`; konstanta versi internal `V1.8` di `GameData` dan `version/name="1.8"` untuk preset Android di `export_presets.cfg`).
- **Engine & Renderer**: **Godot 4.7** (GDScript, tanpa .NET).
  - Desktop menggunakan renderer **Forward Plus** (`d3d12` di Windows).
  - Mobile menggunakan **GL Compatibility** (`etc2_astc` aktif).
  - Resolusi viewport `1280x720` (`canvas_items`, aspect `expand`), dengan sistem tata letak UI internal berbasis tinggi virtual `320 px` (`DESIGN_H = 320.0`, `GameData.RES = Vector2(570, 320)`).
- **Plugin / Addon**:
  - **YATI v1.7.1** (`addons/YATI/`, karya Roland Helmerichs) — Editor plugin untuk mengimpor file peta Tiled (`.tmx`) menjadi `PackedScene` Godot, dipadukan dengan `tools/tiled/map_post_process.gd` untuk mengonversi `TileMap` menjadi `TileMapLayer` dan membuang node helper `object`/`meta`.
- **Target Ekspor (`export_presets.cfg`)**:
  - **Windows Desktop** (`x86_64`) → `build/windows/NarutoSenki.exe`
  - **Android** (`cy.narutosenki.game`, `armeabi-v7a` & `arm64-v8a`) → `../NarutoSenkiCy.apk`
- **Genre & Mekanik Utama**:
  - **2D / 2.5D Side-Scrolling Arena Brawler / MOBA** (porting non-komersial dari *Naruto Senki* versi Cocos2d-x V2/Cysenki).
  - Pertarungan tim **Konoha vs Akatsuki** pada arena satu lane dengan kedalaman sumbu-Y (`y_sort_enabled`), disertai wave minion (*Frog*), pertahanan *Tower* & *Center*, *Guardian* penjaga base, sistem level (Lv 1–6) & EXP, Chakra & *Ougi* (Jutsu pamungkas), sistem *Gear/Shop*, 4 tingkat kesulitan (*Easy / Normal / Hard / Hardcore*), **Training Mode**, serta dukungan kontrol keyboard (`WASD`, `J/U/I/O/K/H/L`, `Esc`, `F11`) maupun kontrol sentuh (*virtual joystick*, tombol layar, dan *Control Layout Editor*).

---

## 2. Struktur Folder & Fungsi Utama

```text
naruto-senki-godot/
├── project.godot               # Konfigurasi engine, autoload, input map, plugin YATI
├── export_presets.cfg          # Konfigurasi ekspor Windows Desktop & Android
├── test_preview.tscn           # Scene uji coba animasi sprite di editor
├── addons/YATI/                # Plugin importer Tiled (.tmx -> PackedScene)
├── scenes/                     # File .tscn (root node ringan yang diisi via skrip)
├── scripts/
│   ├── battle/                 # Sistem pertarungan modular
│   │   ├── arena/              # Spawner skuad/tower/frog/guardian & arena VFX/Ougi cut-in
│   │   ├── heroes/             # Kerangka strategi HeroBehavior & HeroRegistry (ekstensi hero)
│   │   ├── hud/                # Komponen UI HUD (TrainingPanel, BattleMinimap, KillFeed)
│   │   ├── overrides/          # Tabel statis, AI hero, AI summon/clone, dan mekanik khusus
│   │   └── unit/               # Sub-modul BattleCharacter (UnitAI, UnitCombat, UnitStats, UnitTimeline)
│   ├── data/                   # Autoload data global, save/load, audio, lokalisasi, Resource
│   └── ui/                     # Menu, layar pemilihan mode/hero, loading, pause, layout editor, fx
├── assets/                     # Atlas PNG+JSON, SpriteFrames, data unit, audio, font, map
└── tools/                      # Skrip Python/GDScript pipeline konversi & audit (CLI/env portable)
```

### Pemetaan Skrip Utama

#### `scenes/`
Semua `.tscn` di folder ini ringan karena tampilan dibangun secara prosedural oleh skripnya:
- `start_menu.tscn`, `mode_select.tscn`, `select.tscn`, `skill.tscn`, `load.tscn`, `settings.tscn`, `credits.tscn` — Root `Control` untuk masing-masing layar menu.
- `battle.tscn` — Root `Node2D` arena pertarungan dengan container bersih `MapLayer` (`Node2D`) dan `BattleHUD` (`CanvasLayer`); seluruh hero, tower, dan peta di-spawn secara dinamis.
- `battle_unit.tscn` — Template `Node2D` (`BattleCharacter` + `AnimatedSprite2D`) untuk semua entitas unit.

#### `scripts/data/` (Autoload & Data Core)
- `game_data.gd` (`GameData`) — Konstanta global: daftar 36 hero, 11 form, 3 clone, 7 kugutsu, 6 summon, 4 projectile, 77 skill/mon, 9 deskripsi `GEAR_INFO`, `ACTION_FLAGS`, `Z_*`, serta konstanta timing animasi.
- `unit_data.gd` (`UnitData`) — `Resource` kustom (`id`, `source`, `actions: Array[Dictionary]`) penyimpan metadata dan urutan langkah frame/event setiap unit.
- `save_game.gd` (`SaveGame`, **Autoload**) — Menyimpan/memuat `user://savegame.json` (terenkode XOR `0x5A` + Base64): koin, rekor menang & waktu tercepat per hero kanonik, perhitungan skor/rank (`Defeat`, `C`–`SSS`, `SR`–`SSSR`) dengan `coin_mult` per difficulty, pengaturan audio/layar/HUD/`preload`, serta pintasan `F11` fullscreen.
- `audio_manager.gd` (`AudioManager`, **Autoload**) — Mengelola bus `Music`, `SFX` (pool 16 player), dan `Voice` (pool 4 player); menyediakan fade BGM, preloading grup yang menghormati setting `"preload"` di `SaveGame`, serta `clear_stream_cache()` untuk menghemat RAM saat keluar battle.
- `strings.gd` (`Strings`, **Autoload**) — Memuat terjemahan `.translation` (`en`/`zh`) ke `TranslationServer`.

#### `scripts/ui/`
- `game_config.gd` (`GameConfig`, **Autoload**) — Menyimpan state sesi pertandingan lintas scene (`mode`, `difficulty`, `player_roster`, `enemy_roster`, `map_id`, `player_group`, `view_name`) beserta helper `get_difficulty_config()` dan `is_hardcore()`.
- `screen_fx.gd` (`ScreenFx`, **Autoload**) — `CanvasLayer` tertinggi (layer 128) untuk transisi fade antar-scene (`transition_to_scene`), screen flash, dan camera/node shake.
- `start_menu.gd` — Menu utama dengan carousel 3 item (`Play`, `Credits`, `Exit`), running text notice, tombol Settings/News/Login, serta rotasi ilustrasi karakter.
- `mode_select.gd` — Layar pemilihan 5 mode aktif (`1v1`, `3v3`, `4v4`, `deathmatch`, `training`) disertai overlay pemilih 4 tingkat kesulitan (`Easy`, `Normal`, `Hard`, `Hardcore`) untuk mode `1v1`, `3v3`, dan `4v4`.
- `select_layer.gd` — Grid pemilihan hero 3 halaman (36 karakter), penunjukan slot P1/COM & rekan setim (termasuk P1 + Dummy musuh pada `training`), preview potret/nama, info difficulty aktif, serta voice intro.
- `skill_layer.gd` & `skill_labels.gd` — Halaman detail karakter: rank penguasaan, preview transformasi form, dan teks penjelasan 5 skill (`SkillLabels`).
- `load_layer.gd` — Layar loading dengan tip acak, animasi karakter berjalan, pre-resolve aset unit via `UnitLoader`, dan `ResourceLoader.load_threaded_request` untuk `battle.tscn`.
- `settings.gd` — Pengaturan volume `BGM`, `Sound`, `Mute`, serta skala tombol HUD (`HudLayout`).
- `credits_layer.gd` — Halaman disclaimer & kredit.
- `pause_layer.gd` — Overlay pause (`CanvasLayer` layer 40) dengan info difficulty aktif, Resume, Control Layout, Skill Size, Back to Menu (beserta konfirmasi), dan toggle `bgm`/`voice`/`preload`.
- `layout_editor.gd` — Editor drag-and-drop in-game untuk memindahkan posisi 11 kontrol virtual di `BattleHUD`.
- `cc_tips.gd` (`CCTips`) — Toast/popup teks singkat di bagian bawah layar.

#### `scripts/battle/` (Arsitektur Modular)
- **Konteks & Utilitas Inti**:
  - `battle_context.gd` (`BattleContext`) — Registry referensi statis ringan (`current_battle`, `current_hud`, `player()`) yang menggantikan lookup path absolut `/root/Battle`.
  - `unit_loader.gd` (`UnitLoader`) — Resolver & cache `UnitData` + `SpriteFrames` dengan `clear_cache()` yang dipanggil saat keluar dari `battle.tscn` untuk mencegah penumpukan RAM di Android 4GB.
  - `ui_atlas.gd` (`UiAtlas`) — Pembuat & cache `AtlasTexture` dari spritesheet `.png` + `.frames.json`.
  - `map_loader.gd` (`MapLoader`) — Pembaca JSON metadata peta dan tekstur layer PNG dari `assets/maps/generated/`.
  - `game_modes.gd` (`GameModes`) — Definisi 5 mode permainan (`MODES`), tabel terpusat 4 tingkat kesulitan (`DIFFICULTIES`), dan daftar 36 hero (`HEROES`).
  - `ai_director.gd` (`AIDirector`) — Koordinator AI tingkat tim (`attack`, `defend`, `retreat`, `clear_frogs`), aktif untuk tim musuh pada difficulty `hard`/`hardcore` di mode `3v3`/`4v4`.
  - `gear_shop.gd` (`GearShop`), `result_screen.gd` (`ResultScreen`), `effect_defs.gd`, `effect.gd`, `ougi_cutin.gd`, `ougi_gauge.gd`, `hud_layout.gd`.
- **Koordinator Arena & Sub-Modul (`scripts/battle/arena/`)**:
  - `battle.gd` — Koordinator utama alur pertandingan: konfigurasi sesi, BGM/rotasi playlist, setup peta & kamera, kontrol Training Mode, kondisi menang/kalah, dan transisi ke `ResultScreen`.
  - `arena/battle_spawner.gd` (`BattleSpawner`) — Spawn skuad hero, Tower/Center, Guardian (`Han`/`Roshi`), gelombang *Frog*, serta eskalasi tier Frog saat tower hancur.
  - `arena/battle_vfx.gd` (`BattleVfx`) — Teks melayang damage/heal/koin, spawn VFX arena (`Effect`), dan orkestrasi *Ougi Cut-In* (`OugiBlend`, pause tree, penyembunyian VFX sementara).
- **Entitas Unit & Sub-Modul (`scripts/battle/unit/`)**:
  - `battle_character.gd` (`BattleCharacter`) — *Facade/orchestrator* unit: properti publik, `enum St`, sinyal, siklus hidup Godot, input pemain, fisika gerak & arc 2.5D, reborn, `load_unit`, `transform_form`, spawning, visual/shadow, serta wrapper delegasi ke 4 modul.
  - `unit/unit_ai.gd` (`UnitAI`) — Throttling AI, Frog/Mon/Hero AI, integrasi `AIDirector`, *combat point*, retreat/base check, AI beli/pakai Gear & Ramen, dan 5 perilaku taktis difficulty (`ai_y_align`, `ai_combo_chain`, `ai_smart_kite`, `ai_focus_low_hp`, `ai_dodge_ougi`).
  - `unit/unit_combat.gd` (`UnitCombat`) — Hitbox overlap, proyektil, `apply_damage`, reaksi hit & CC, mind control, latch/sticking, buff/aura, deheal/DoT, pull, serta award koin/XP kill.
  - `unit/unit_stats.gd` (`UnitStats`) — Parsing stat, Level 1–6 & EXP, scaling difficulty, cooldown/chakra, timer, efek Gear Shop, item/ramen, HP bar, serta avatar Heart/Bamen.
  - `unit/unit_timeline.gd` (`UnitTimeline`) — Interpreter timeline frame-event animasi, `play_loop`, `start_action`, `dispatch_event`, `change_action`/`resume_action`, slot/flag, Minato Rasengan, dan `command*`.
- **Overrides & Kerangka Ekstensi Hero (`scripts/battle/overrides/`, `scripts/battle/heroes/`)**:
  - `battle_overrides.gd` (`BattleOverrides`) — *Facade* tipis (~305 baris) yang mengekspor ulang seluruh 19 konstanta statis dan meneruskan panggilan ke `HeroRegistry` terlebih dahulu sebelum fallback ke modul `overrides/`.
  - `overrides/override_tables.gd` (`OverrideTables`) — Seluruh tabel statis (`MON_SPAWN`, `GEAR_BUY`, `CHANGE_ACTIONS`, `TRANSFORMS`, `CLONE_*`, dll.) + helper query.
  - `overrides/override_hero_ai.gd` (`OverrideHeroAI`) — Prioritas & fallback AI spesifik 36 hero (dikelompokkan per desa/faksi) serta Guardian AI.
  - `overrides/override_summon_ai.gd` (`OverrideSummonAI`) — AI summon, clone, kugutsu, dan mon (`Kage`, `Mask*`, `Slug`, `Centipede`, `Kurama`, `Akamaru`, `Karasu`/`Sanshouuo`/`Saso`, `Parents`, Path Pain, Naruto clone).
  - `overrides/override_mechanics.gd` (`OverrideMechanics`) — `create_clone`, pasif/reduksi damage, Lee 8 Gates (`hachimon`), Kakuzu hearts, Hidan curse reflect, Tobi phasing, trap khusus, dan aturan lock/dealloc.
  - `heroes/hero_behavior.gd` (`HeroBehavior`) & `heroes/hero_registry.gd` (`HeroRegistry`) — Pola Strategy/Registry agar karakter baru di Tahap 4 dapat didaftarkan secara modular tanpa menumpuk di `override_*.gd`.
- **HUD & Sub-Komponen (`scripts/battle/hud/`)**:
  - `hud.gd` (`BattleHUD`) — Joystick virtual, tombol skill/ougi/item/gear, status plate dengan *dirty-check* label, integrasi `LayoutEditor` & `GearShop`, serta delegasi ke 3 sub-komponen.
  - `hud/training_panel.gd` (`TrainingPanel`) — Panel latihan *collapsible* (`NO CD`, `SPEED`, `FULL CKR`, `MAX LV`, `+3000 COIN`, `HEAL / RESET`, `DUMMY: IDLE / ATTACK`), hanya di-instantiate saat `training`.
  - `hud/battle_minimap.gd` (`BattleMinimap`) — Pelacakan & pembaruan ikon hero/tower/guardian pada minimap dengan throttling 12 Hz.
  - `hud/kill_feed.gd` (`KillFeed`) — Antrean banner kill, kill streak (`DoubleKill`–`MonsterKill`), animasi shake, dan announcer suara.

#### `assets/` & `tools/`
- `assets/atlas/` — Spritesheet UI, efek, map, potret, dan unit beserta indeks `.frames.json`.
- `assets/data/units/` — 156 pasangan `.json` + `.tres` (`UnitData`) untuk seluruh unit.
- `assets/sprites/Unit/` — `SpriteFrames` `.tres` hasil generasi untuk seluruh unit.
- `assets/maps/` — `1.tmx`–`5.tmx` beserta `.png` tileset/background, dan folder `generated/` berisi layer PNG komposit + `1.json`–`6.json`.
- `assets/audio/` — SFX, voice, suara menu, dan 15 track `Battle1..15.ogg`, diindeks oleh `assets/data/audio_manifest.json`.
- `tools/` — Skrip Python konversi aset (`tools/cocos_import/*.py`), generator map (`make_long_map.py`), dan audit timing (`audit_animation_timing.py`) yang seluruhnya kini mendukung argumen CLI (`--godot`, `--cocos` / `--src-dir`) dan *environment variable* (`NARUTO_SENKI_GODOT`, `NARUTO_SENKI_COCOS`) dengan default relatif terhadap root repositori.

---

## 3. Alur Permainan (Game Flow & Scene Loop)

Perpindahan antar-scene menggunakan `ScreenFx.transition_to_scene(path, duration)` pada layer 128 (`PROCESS_MODE_ALWAYS`), sedangkan konfigurasi sesi dibawa oleh singleton `GameConfig`.

```text
                       ┌──────────────────────────┐
                       │   start_menu.tscn        │◄──────────────────────────────┐
                       │ (Play / Credits / Exit / │                               │
                       │  Settings / News / Login)│                               │
                       └────┬──────┬─────────┬────┘                               │
                            │      │         │                                    │
               [Credits]    │      │         │  [Settings]                        │
          ┌─────────────────┘      │         └──────────────────┐                 │
          ▼                        │ [Play]                     ▼                 │
   credits.tscn                    ▼                     settings.tscn            │
                            mode_select.tscn                                      │
                             │  (1v1/3v3/4v4 -> Difficulty Popup:                 │
             [no_pick:       │   Easy / Normal / Hard / Hardcore)                 │
              Deathmatch]    │            │                                       │
                             │            ▼                                       │
                             │       select.tscn ◄───────► skill.tscn             │
                             │            │                                       │
                             └─────┬──────┘ [randomize_map()]                     │
                                   ▼                                              │
                              load.tscn                                           │
                      (Preload unit & battle.tscn)                                │
                                   │                                              │
                                   ▼                                              │
                              battle.tscn                                         │
                        ├──► PauseLayer ──► [Back to Menu / Yes] ─────────────────┤
                        └──► Victory/Defeat ──► ResultScreen ──► [Close] ─────────┘
```

### Rincian Alur Scene
1. **Main Menu (`start_menu.tscn`)**: Scene awal (`run/main_scene`). Pengguna menggeser/mengetuk carousel 3 opsi (`play`, `credits`, `exit`), atau membuka `settings.tscn` / popup `CCTips` (`news_btn`, `login_btn`).
2. **Mode Select (`mode_select.tscn`)**: Menampilkan 5 kartu mode (`1v1`, `3v3`, `4v4`, `deathmatch`, `training`). Pada `1v1`, `3v3`, dan `4v4`, konfirmasi kartu membuka overlay pilihan 4 tingkat kesulitan (`Easy`, `Normal`, `Hard`, `Hardcore`). Mode `deathmatch` (`no_pick`) langsung mengacak map (`1..5`) menuju `load.tscn`, sedangkan `training` otomatis me-reset `difficulty = "normal"` lalu masuk ke `select.tscn`.
3. **Character Select (`select.tscn`) & Skill Info (`skill.tscn`)**:
   - Menyesuaikan ukuran `player_roster` & `enemy_roster` di `GameConfig` sesuai mode (pada `training`: 1 hero P1 + 1 Dummy musuh; slot kosong diisi acak saat Start).
   - Menampilkan badge difficulty aktif untuk mode bertingkat kesulitan.
   - Tombol `Skill` membuka `skill.tscn` untuk detail 5 skill, rekor menang, dan preview transformasi; tombol `Start` memanggil `GameConfig.randomize_map()` lalu pindah ke `load.tscn`.
4. **Loading (`load.tscn`)**: Memanggil `UnitLoader.resolve()` untuk hero di roster dan menjalankan `ResourceLoader.load_threaded_request("res://scenes/battle.tscn")`.
5. **Battle (`battle.tscn`)**: Berjalan hingga seluruh *Tower/Center* salah satu tim hancur, atau salah satu tim mencapai `kill_target` (15 kill di `deathmatch`). Pada `training`, pertarungan berjalan tanpa akhir otomatis dan tidak mencatat hasil ke `SaveGame`.
6. **Result & Loop Kembali**: `Battle._end_match()` menghitung skor, memanggil `SaveGame.record_match()` dengan pengali `coin_mult`, lalu menampilkan `ResultScreen` (termasuk label difficulty). Keluar dari `battle.tscn` otomatis membersihkan cache `UnitLoader` (dan cache stream `AudioManager` bila setting `"preload"` nonaktif).

---

## 4. Arsitektur Sistem Inti (Core Systems)

### A. Battle System (`battle.gd`, `arena/`, `unit/`, `unit_loader.gd`, `battle_overrides.gd`)

- **Pemuatan Unit & Memori (`UnitLoader`)**: `UnitLoader.resolve(name, kind)` memuat pasangan `UnitData` (`.tres`) dan `SpriteFrames` (`.tres`) dari 8 kategori (`Ninja`, `Kuchiyose`, `Kugutsu`, `Guardian`, `Mon`, `Projectile`, `Tower`, `Frog`) dengan cache statis yang dikosongkan melalui `UnitLoader.clear_cache()` di `Battle._exit_tree()`.
- **Spawning & Arena (`BattleSpawner` + `battle.gd`)**:
  - Seluruh hero di-spawn dinamis lewat `BattleSpawner.spawn_hero()`. Mode `1v1` memberi modal awal khusus (`coin = 3000`, `exp = 2500` → Level 6, `ckr = 25000`, HP penuh). Mode `training` menempatkan Player dan Dummy berhadapan di tengah lane tanpa wave Frog maupun Guardian.
  - Tower (`TowerData`, HP 50.000) dan Center (`CenterData`, HP 80.000) menerima damage dari basic attack atau hit `n_hit`.
  - Gelombang *Frog* muncul setiap `15.0` detik di semua tingkat kesulitan (6 unit/sisi), dengan eskalasi tier (`KotetsuFrog` → `IzumoFrog` → `KakashiFrog`; `FemalePainFrog` → `PainFrog` → `ObitoFrog`) seiring hancurnya tower.
  - Pada difficulty `hardcore`, jika HP *Center* turun di bawah 80% (`GUARDIAN_TRIGGER = 0.8`), `BattleSpawner` memanggil Guardian (`Han` / `Roshi`) Level 6.
- **Entitas Unit Modular (`BattleCharacter` + `unit/`)**:
  - `UnitTimeline` memutar timeline langkah `frame` (`5 fps` Idle, `10 fps` aksi lain) dan `event` (`setDelay`, `setAttackBox`, `setMove`, `setCharge`, `setJump`, `setBuff`, `setClone`, `setMon`, `setBullet`, `setTrap`, `setCommand`, `setTransform`, `setOugis`, dll.).
  - `UnitCombat` menangani deteksi overlap X/Y, reaksi hit (`l_hit`, `c_hit`, `o2_hit`, `ob_hit`, `f_hit`, `ac_hit`, `o_hit`, `ab_hit`, `ct_hit`, `sl_hit`, `ts_hit`), kalkulasi damage + armor + `damage_reduction()`, deheal/DoT, mind control, serta award koin/XP.
  - `UnitStats` menangani Level 1–6, EXP, Chakra (`ckr`/`ckr2`), cooldown, efek 9 item Gear Shop, HP bar, dan scaling stat khusus hero AI musuh berdasarkan profil difficulty.
- **Overrides & Ekstensi (`BattleOverrides` + `overrides/` + `heroes/`)**:
  - `BattleOverrides` mengecek `HeroRegistry.get_behavior(unit_name)` terlebih dahulu; jika tidak terdaftar, fallback ke `OverrideTables`, `OverrideHeroAI`, `OverrideSummonAI`, atau `OverrideMechanics`.

### B. AI System (`ai_director.gd`, `unit/unit_ai.gd`, `overrides/override_hero_ai.gd`, `overrides/override_summon_ai.gd`)

Arsitektur AI memiliki dua lapis dengan 4 tingkat kesulitan yang hanya diterapkan pada **hero AI musuh** (rekan AI pemain dan Dummy `training` tetap memakai profil standar):

1. **AI Taktis Per-Unit (`UnitAI`)**:
   - **Difficulty Scaling (`GameModes.DIFFICULTIES`)**:
     - `easy` (*Genin*): tick `0.35s`, hesitation `35%`, HP/damage `0.8x`, CD `1.25x`, CKR `0.8x`, maks 1 gear, tanpa Substitution Log, `coin_mult = 0.75x`.
     - `normal` (*Chunin*): tick `0.15s`, stat `1.0x`, `ai_y_align` aktif, `coin_mult = 1.0x`.
     - `hard` (*Jonin*): tick `0.06s`, HP `1.2x`, damage `1.15x`, CD `0.85x`, CKR `1.25x`, instant gear buying, aggressive Sub Log, + taktik `ai_y_align`, `ai_combo_chain`, `ai_smart_kite`, `ai_focus_low_hp`, `coin_mult = 1.5x`.
     - `hardcore` (*Kage*): tick `0.03s`, HP `1.45x`, damage `1.3x`, CD `0.70x`, CKR `1.5x`, seluruh 5 flag taktis termasuk `ai_dodge_ougi` (menghindar/counter saat lawan memulai animasi Ougi), rotasi musik hardcore, Guardian, dan `coin_mult = 2.0x`.
   - **Frog, Mon, Summon & Clone AI**: Frog ditangani oleh `UnitAI.handle_frog_ai()`, sedangkan perilaku khusus summon/clone/kugutsu/mon didelegasikan ke `OverrideSummonAI`.
   - **Hero AI**: Menggabungkan `OverrideHeroAI` (spesifik 36 hero) dengan fallback `UnitAI.hero_priority()` dan `combat_point_contribution()` (sudah diperbaiki mengecek `_can[1]`, `_can[2]`, `_can[3]`).

2. **AI Strategis Tingkat Tim (`AIDirector`)**:
   - Diperbarui tiap interval `3.0` / `5.0` / `7.0` detik (`defend`, `clear_frogs`, `retreat`, `attack`).
   - Aktif untuk tim musuh pada difficulty `hard` dan `hardcore` di mode tim (`3v3` & `4v4`).

### C. Data & Config (`scripts/data/`, `effect_defs.gd`, `game_modes.gd`, `gear_shop.gd`)

- **Resource `.tres`**: `UnitData` (`assets/data/units/`) dan `SpriteFrames` (`assets/sprites/Unit/`).
- **Tabel Terpusat di Skrip**: `GameModes` (5 mode + 4 difficulty + 36 hero), `OverrideTables` (tabel spawn mon, gear AI, transformasi, `CHANGE_ACTIONS`), `GameData` (konstanta unit & 9 gear), `EffectDefs` (mapping VFX), dan `SkillLabels` (deskripsi skill).
- **Audio & Save**: `audio_manifest.json` untuk preloading opsional sesuai setting `"preload"`, dan `SaveGame` (`user://savegame.json`) dengan obfuscation XOR `0x5A` + Base64.

### D. Map & UI (`map_loader.gd`, `hud.gd`, `hud/`, `arena/battle_vfx.gd`, `ougi_cutin.gd`)

- **Map**: Metadata spawn/tower dari `assets/maps/generated/<id>.json`; visual memprioritaskan `assets/maps/<id>.tmx` (YATI `TileMapLayer`) dengan fallback PNG komposit dan backdrop pada `CanvasLayer` (`layer = -1`).
- **HUD Modular**: `BattleHUD` menampung joystick virtual, tombol aksi, `GearShop`, `PauseLayer`, dan `LayoutEditor`, sementara `TrainingPanel`, `BattleMinimap` (update 12 Hz), dan `KillFeed` dipisah ke `scripts/battle/hud/`. Label status (`hp`, `exp`, `coin`, `K/D`, skor, jam, angka CD, label lock Ougi) menerapkan *dirty check* sehingga hanya memperbarui node `Label` saat nilai berubah.
- **Arena VFX & Ougi Cut-In (`BattleVfx` + `OugiCutIn`)**: Mengelola angka damage/heal/koin melayang, efek arena (`Effect`), serta animasi cut-in Ougi penuh saat event `setOugis`.

---

## 5. Status Fitur Saat Ini (Implemented vs Placeholder / WIP)

### Fitur yang Sudah Berfungsi Penuh
- **Roster Lengkap**: 36 hero playable, 11 form lanjutan/Path, 3 clone, 7 kugutsu, 6 summon, 2 guardian, 6 frog, serta seluruh proyektil/trap.
- **5 Mode Permainan & 4 Tingkat Kesulitan**: `1v1`, `3v3`, `4v4` (*Easy / Normal / Hard / Hardcore*), `Deathmatch` (15 kill, random swap on respawn), dan `Training Mode` dengan panel latihan *collapsible*.
- **Arsitektur Modular & Hemat RAM**: Pemisahan `unit/`, `overrides/`, `heroes/`, `hud/`, `arena/`, penghapusan ketergantungan `/root/Battle` via `BattleContext`, pembersihan cache `UnitLoader` & `AudioManager`, setting `"preload"` berfungsi penuh, serta optimasi polling HUD & minimap 12 Hz.
- **Audio, Save, & Kontrol**: Volume BGM/SFX/Voice terpisah, mute, fullscreen (`F11`), rotasi BGM hardcore, kontrol sentuh + keyboard, skala tombol, dan `LayoutEditor`.

### Fitur Setengah Jadi atau Placeholder
1. **Menu Online / News / Login (`start_menu.gd`, `strings.csv`, `game_data.gd`)**: Tombol `news_btn` dan `login_btn` masih menampilkan toast `CCTips`; `GameData.SERVER` belum digunakan untuk fitur jaringan.
2. **Pemilihan Faksi (`GameConfig.player_group`)**: Engine mendukung bermain di tim Akatsuki, tetapi belum ada tombol UI di `mode_select.gd` / `select_layer.gd` untuk mengganti default `"Konoha"`.
3. **Map 6 (`assets/maps/generated/6.*`)**: Aset map panjang masih tersimpan di repo, namun tidak masuk rotasi map `1..5` setelah mode `all_vs_all` dihapus.
4. **Lokalisasi (`strings.gd`, `strings.csv`, `skill_labels.gd`)**: Belum ada pemilih bahasa di `settings.gd`; sebagian besar teks UI dan deskripsi skill masih berbahasa Inggris.
5. **Aset Tidak Terpakai**: `assets/gamemode/` (`6.png`, `chain_mask.png`, `chain_mask2.png`) dan `test_preview.tscn` belum direferensikan saat runtime.

---

## 6. Potensi Masalah / Tech Debt & Area Pengembangan

1. **Deteksi Hitbox Manual `O(N)` Tanpa Spatial Partition**:
   - `UnitCombat.attack()` dan deteksi proyektil melakukan iterasi seluruh grup `"characters"`. Bebannya ringan pada mode `1v1`–`4v4`, namun tetap layak dioptimalkan jika jumlah entitas aktif meningkat drastis di mode masa depan.
2. **Migrasi Bertahap ke `HeroBehavior` (`scripts/battle/heroes/`)**:
   - Kerangka `HeroBehavior` + `HeroRegistry` sudah terpasang di `BattleOverrides`, sedangkan 36 hero bawaan masih dilayani oleh `override_hero_ai.gd` (~3.059 baris) dan `override_mechanics.gd`. Hero baru di Tahap 4 sebaiknya langsung ditulis sebagai subclass `HeroBehavior` terpisah.
3. **UI Prosedural Tanpa Preview Visual Editor**:
   - Seluruh layar menu dan `BattleHUD` masih dirakit lewat skrip dengan koordinat Y-up (`DESIGN_H = 320.0`), sehingga perubahan layout tetap memerlukan pengetesan runtime di editor/perangkat.
4. **Duplikasi Data Unit (`.json` + `.tres`)**:
   - `assets/data/units/` menyimpan file `.json` mentah berdampingan dengan `.tres` (`UnitData`) hasil `gen_unit_tres.py` (berguna untuk audit `audit_animation_timing.py`, tetapi dapat dikecualikan dari ekspor rilis untuk mengecilkan ukuran APK).
