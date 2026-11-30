# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

"Hayatta Kal" is a top-down survival game (auto-firing crossbow, gems, level-up cards, waves) written in GDScript for **Godot 4.7** (Forward Plus). It is being turned into a 6-stage fantasy campaign; the plan is in `docs/ROADMAP.md` (phases) and `docs/superpowers/plans/`. Player-facing text (UI, upgrade titles, story, README) is Turkish; keep it Turkish. Code and comments are English.

## Commands

Godot is not on PATH; ask the user for the path to the Godot 4.7 console executable (`Godot_v4.7.x-stable_win64_console.exe`) and call it by full path. After adding a new `class_name`, run `godot --headless --path . --import --quit` once so the class cache knows it.

- Unit tests: `godot --headless --path . res://tests/run_tests.tscn` (exit code 1 on failure). Tests run as a scene, not with `--script`, because the `Audio` autoload must exist. They point `Campaign.save_path` at `user://test_save.cfg`.
- Stage flow test: `godot --headless --path . res://tests/stage_flow_test.tscn` plays stage 1 with an unkillable hero and checks the win is saved (~30 s real time).
- Boss: `Boss` (extends `Enemy`, `scripts/boss.gd`) alternates a telegraphed ground slam (`GroundTelegraph`, damage lands when the fill is full) with summoning fast enemies, and slams three times in a row below half health. `WaveDirector.boss_due()` spawns one in a campaign stage's last wave (so the stage only ends once the boss is dead, since clearing needs zero enemies) and every 10th wave in endless mode. Stage boss name and tint live in `Campaign.STAGES[i].boss`; `director.boss_spawned` drives the HUD boss bar (`Hud.show_boss`). Boss health and damage are untested by hand; tune `Enemy.STATS[Kind.BOSS]` and the `Boss` constants.
- Story and gold: `Story` (`scripts/story.gd`) holds the Turkish dialogue (`INTRO[i]` before stage i, shown only on the first visit per session and only if the stage is not cleared; `OUTRO[i]` after the first clear; the last outro is the ending). `DialogueScreen` plays pages `[speaker, text]` (Enter/Space/click advance, Esc skips) and works while paused. `Main._begin_stage` holds the waves back until the intro ends; `Main._win` plays the outro and then shows the victory panel. Set `Story.skip = true` in tests (the autopilot skips it itself).
- Gold and shop: enemies add `Enemy.GOLD[kind]` to `Player.gold`; a win banks all of it and a death half of it into `Shop` (save section `shop`). The map's shop (`Shop.ITEMS`: armour, bow, legs, pocket; cost `50 * (level + 1)`) gives small permanent bonuses applied by `Shop.apply(player)` at every run start. `Campaign.reset()` also clears the shop.
- Story flow test: `godot --headless --path . res://tests/story_flow_test.tscn` checks intro gating, outro, gold banking and replay behaviour (refuses to run if the autopilot flag file exists).
- Polish: `Settings` (music/effects volume, save section `settings`, kept by `Campaign.reset()`) drives the `Music` and `SFX` buses that the `Audio` autoload creates; `SettingsPanel` (sliders) is used by the map's "Ayarlar" overlay and by `PauseMenu` (Esc in a run, toggled in `Main._toggle_pause`; ignored during dialogue, card choice, game over or another pause). `Fx.burst` makes capped one-shot `CPUParticles3D` bursts (hit sparks, deaths, gem pickups, level-ups, boss slams); it sets `local_coords = true` because in 4.7 world-space bursts all appeared at the world origin (found by screenshot, not by any test). `Main.shake()` jitters the camera (boss slams, hits of 5+ HP). Per-stage music tone and a balance pass are not done.
- Hero stats HUD: `StatsPanel` (top right, built by `Hud`, bound with `hud.bind_player`) lists damage, fire rate, speed and arrows always, and pierce, crit, regen, pickup, blast and blades once their card is taken, each with its real value and pips for the card level. It refreshes on `Player.stats_changed`, which `apply_upgrade`, `start_at_level` and `Shop.apply` emit: any new stat-changing code must emit it too. The XP bar shows `xp / need`, and a kill shows `+XP` as `Fx.floating_text` (capped at 24) even though the XP itself arrives when the gem is picked up.
- Polish flow test: `godot --headless --path . res://tests/polish_flow_test.tscn` checks pause toggling, shake and particle counts.
- Boss behaviour test: `godot --headless --path . res://tests/boss_behavior_test.tscn` checks telegraph, slam, summon, HUD bar and the splitter burst.
- Upgrade behaviour test: `godot --headless --path . res://tests/upgrade_behavior_test.tscn` plays pierce, explosive arrows, orbiting blades and regen in the real scene.
- Enemy behaviour test: `godot --headless --path . res://tests/enemy_behavior_test.tscn` checks a spitter fires, a charger dashes and an elite spawns with elite health.
- Screenshot a scene: `godot --path . res://scenes/map.tscn --write-movie <dir>/shot.png --fixed-fps 10 --quit-after 10` (opens a window, writes PNG frames).

- Run the game: open `project.godot` and press F5, or `godot --path .`
- Run a scene directly: `godot --path . res://scenes/main.tscn` (skips the intro)
- Export: presets "Linux" and "Windows" in `export_presets.cfg` write to `build/` (gitignored): `godot --headless --export-release Windows`
- Regenerate sound effects: `python3 tools/gen_sfx.py` (needs numpy and scipy; writes `assets/audio/sfx/*.wav`, deterministic)

## Architecture

Scene flow: `intro_video.tscn` (main scene, plays `assets/video/intro.ogv`) → `intro.tscn` (in-engine cutscene using the game's own models) → `map.tscn` (campaign map) → `main.tscn` (one stage, or endless mode). Space/Enter/Esc skip the intros. In game `R` reloads `main.tscn` (retry), `M` after death or Enter after a win returns to the map.

Campaign (`scripts/campaign.gd`): `Campaign.STAGES` holds each stage's name, story, wave count and `wave_offset` (difficulty shift). All stages look the same on purpose (no per-stage colours). The chosen stage crosses scene changes in the static `Campaign.selected` (`-1` = endless). Only progress (`unlocked`, `completed`) is saved, in `user://save.cfg` section `campaign`; the endless best time stays in `score/best_time`. The hero's level, XP and cards are never saved or carried over. Instead each stage has a fixed `start_level` (1, 6, 9, 12, 15, 18): `Player.start_at_level` hands out that many minus one free cards in the fixed order of `Upgrades.STARTER_ORDER` (respecting caps) and sets level and XP, so every attempt starts identically. Endless mode starts at level 1. The permanent `Shop` bonuses stack on top. The start levels are a first guess; tune them in `Campaign.STAGES`.

`scripts/main.gd` (`class_name Main`) is the game controller and wires everything with signals in `_ready()`. For a campaign stage it sets `WaveDirector.max_waves`/`wave_offset`; `WaveDirector.stage_cleared` triggers the win (deferred until an open card choice is done). `Player` signals (`health_changed`, `xp_changed`, `leveled_up`, `died`) feed the `Hud`, level-up screen and game-over; `WaveDirector` gets its `player`, `enemy_parent` and `gem_parent` injected. It also owns the camera follow, the elapsed timer, and the best-time save (`user://save.cfg`). Level-up pauses the tree (`get_tree().paused`); queued levels are tracked in `player.pending_levels`.

- `Audio` (`scripts/audio.gd`) is the only autoload. It survives scene changes so music continues across intro, game and restarts; it uses a voice pool and drops identical sounds retriggered within `MIN_GAP`. Call `Audio.play(name, volume_db, pitch_jitter)` / `Audio.music(...)`.
- Entities find each other through node groups (`enemies`, `gems`), not references. Enemies and gems are created in code (`Enemy.new()`, `setup(kind, hp_mult, speed_mult, dmg_mult)`), not as scenes. `WaveDirector` scales hp/speed/damage per wave; it is endless unless `max_waves` is set.
- Enemy kinds (`Enemy.Kind`): fast, brute, plus splitter (bursts into two `MINI`s via `Enemy.spawn_child`), spitter (keeps distance, fires `EnemyShot`), charger (windup flash, then a dash) and elite (huge, 20 XP). The last three reuse the fast/brute GLBs with `CharacterVisual.tint`. `WaveDirector.kind_chances(eff)` unlocks them by *effective* wave `eff = wave + wave_offset` (splitter 6, spitter 5, charger 9, elite 12), so later stages meet them sooner. `hp_mult`/`dmg_mult` also grow exponentially past eff 14 so endless mode keeps up with a hero who has every card. Waves up to 10 were play-tested and softened once; later waves are still reasoning only.
- `Upgrades.POOL` (`scripts/upgrades.gd`) is the card list; `Player.apply_upgrade(id)` implements each effect and `player.taken` counts picks against `Upgrades.cap()` (`max + cap_bonus * step`). `Upgrades.FALLBACK` cards are uncapped and fill the hand, so a level-up always offers 3 cards. Adding an upgrade means touching both files, plus an icon `assets/icons/<id>.png` (a test fails if any card lacks one). Arrows test their whole path each frame (`Projectile`), so an enemy standing on the hero can still be hit, and a multishot fan is only `Player.FAN_DEGREES` (6°) apart so an even number of arrows (no centre arrow) still hits a standing spitter at 12 units. Arrow cards (`pierce`, `explosive`, `crit`) are copied onto each `Projectile` in `Player._shoot`; `orbit` adds a `BladeOrbit` child that damages enemies itself; `regen` ticks in `Player._physics_process`.
- Missing card icons: `python3 tools/gen_placeholder_icons.py` draws simple placeholders (never overwrites). Real art goes in under the same file name; prompts for an external image AI are in `docs/ICON_PROMPTS.md`.
- Input actions are registered in code by `Main.ensure_input()` (not in `project.godot`), so new actions go there.
- `ModelUtil` / `CharacterVisual` load GLB models by path and tolerate missing files (placeholder fallback). `fix_meshy_materials` must be applied to Meshy-generated GLBs (strips emissive and metallic).
- `Arena` builds the floor, bounds and prop ring procedurally with a fixed RNG seed (7), so the layout is identical every run. Enemies spawn outside the prop ring; one that stays blocked by a prop turns off prop collision briefly (`Enemy._unstick`), otherwise a stage's last wave could never be cleared.
- `scripts/map_screen.gd` draws the map entirely in `_draw()` on a 1600x900 canvas (`POINTS` are the node centres).

### Autopilot (debug tuning bot)

Creating a file named `autopilot` in Godot's `user://` dir (`%APPDATA%/Godot/app_userdata/Hayatta Kal/`), on a **debug build only**, makes the game skip the intros, start the highest unlocked stage from the map, run the player with `Autopilot.steer()`, pick random upgrades, run at 3x time scale and 180 physics ticks, print `AUTOPILOT ...` on death or win, and continue on its own. Delete the file to return to normal play. It writes to the user's real save file: back up `save.cfg` first and restore it after. The bot is weak (dies around wave 4 of stage 1), so it measures relative balance, not whether a human can win.

## Gotchas

- The intro video is loaded by path only, so export presets must keep `export_filter="all_resources"` (or include `*.ogv`), or the game silently skips it. Presets exclude `tools/*`, `addons/*` and `tests/*`.
- `assets/` (models, textures, music, video) is not under the MIT license; code is. Assets were generated with Higgsfield/Meshy.
- `.godot/`, `build/`, `addons/beckett/`, `.mcp.json`, `.cursor/` are gitignored local tooling; don't commit them.
