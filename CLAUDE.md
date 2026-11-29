# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

"Hayatta Kal" is a top-down survival game (auto-firing crossbow, gems, level-up cards, endless waves) written in GDScript for **Godot 4.7** (Forward Plus). There is no build system, linter or test suite. Player-facing text (UI, upgrade titles, README) is Turkish; keep it Turkish.

## Commands

Godot is not on PATH here. Use the Godot 4.7 editor or its executable:

- Run the game: open `project.godot` and press F5, or `godot --path .`
- Run a scene directly: `godot --path . res://scenes/main.tscn` (skips the intro)
- Export: presets "Linux" and "Windows" in `export_presets.cfg` write to `build/` (gitignored): `godot --headless --export-release Windows`
- Regenerate sound effects: `python3 tools/gen_sfx.py` (needs numpy and scipy; writes `assets/audio/sfx/*.wav`, deterministic)

## Architecture

Scene flow: `intro_video.tscn` (main scene, plays `assets/video/intro.ogv`) → `intro.tscn` (in-engine cutscene using the game's own models) → `main.tscn` (the game). Space/Enter/Esc skip. `R` reloads `main.tscn` via `reload_current_scene`.

`scripts/main.gd` is the game controller and wires everything with signals in `_ready()`: `Player` signals (`health_changed`, `xp_changed`, `leveled_up`, `died`) feed the `Hud`, level-up screen and game-over; `WaveDirector` gets its `player`, `enemy_parent` and `gem_parent` injected. It also owns the camera follow, the elapsed timer, and the best-time save (`user://save.cfg`). Level-up pauses the tree (`get_tree().paused`); queued levels are tracked in `player.pending_levels`.

- `Audio` (`scripts/audio.gd`) is the only autoload. It survives scene changes so music continues across intro, game and restarts; it uses a voice pool and drops identical sounds retriggered within `MIN_GAP`. Call `Audio.play(name, volume_db, pitch_jitter)` / `Audio.music(...)`.
- Entities find each other through node groups (`enemies`, `gems`), not references. Enemies and gems are created in code (`Enemy.new()`, `setup(kind, hp_mult, speed_mult, dmg_mult)`), not as scenes. `WaveDirector` scales hp/speed/damage per wave and has no final wave.
- `Upgrades.POOL` (`scripts/upgrades.gd`) is the card list; `Player.apply_upgrade(id)` implements each effect and `player.taken` counts picks against each card's `max`. Adding an upgrade means touching both, plus an icon in `assets/icons/`.
- Input actions are registered in code by `Main.ensure_input()` (not in `project.godot`), so new actions go there.
- `ModelUtil` / `CharacterVisual` load GLB models by path and tolerate missing files (placeholder fallback). `fix_meshy_materials` must be applied to Meshy-generated GLBs (strips emissive and metallic).
- `Arena` builds the floor, bounds and prop ring procedurally with a fixed RNG seed (7), so the layout is identical every run.

### Autopilot (debug tuning bot)

Creating a file named `autopilot` in Godot's `user://` dir, on a **debug build only**, makes the game skip the intros, run the player with `Autopilot.steer()`, pick random upgrades, run at 3x time scale and 180 physics ticks, print `AUTOPILOT run: ...` on death and auto-restart. Use it to measure run length after changing wave or upgrade numbers. Delete the file to return to normal play.

## Gotchas

- The intro video is loaded by path only, so export presets must keep `export_filter="all_resources"` (or include `*.ogv`), or the game silently skips it. Presets exclude `tools/*` and `addons/*`.
- `assets/` (models, textures, music, video) is not under the MIT license; code is. Assets were generated with Higgsfield/Meshy.
- `.godot/`, `build/`, `addons/beckett/`, `.mcp.json`, `.cursor/` are gitignored local tooling; don't commit them.
