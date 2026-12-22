# AGENTS.md

Dart is a controller-first 2D twin-stick arena game. Godot 4.8, GL Compatibility, GDScript only. Read `DESIGN.md` before changing gameplay; it is at milestone 2 (a run), so don't add art or presentation ahead of it.

## Commands

- Run: `godot --path .`
- After a fresh clone or a new `class_name`: `godot --headless --path . --import`
- Test: `godot --headless --path . res://tests/smoke_test.tscn` (passes only if it prints `ALL TESTS PASSED`)

The smoke test drives the main scene with synthetic gamepad events. It can't judge feel, rumble or real hardware; those need a person with a controller.

## Layout

- `scripts/autoload/controls.gd`: gameplay input, active device, button prompts
- `scripts/autoload/feel.gd`: rumble, shake, hit-stop
- `scripts/player.gd`: movement, dart, aim assist, health
- `scripts/bird.gd`: the player's look only; the hitbox is on `player.gd`
- `assets/raw/`: generated originals, ignored by Godot. Cropped game versions go in `assets/sprites/`
- `scripts/enemy.gd`: chaser and shielded enemy
- `scripts/upgrades.gd`: upgrade names and text; their effects are in `player.gd`
- `scripts/main.gd`: waves, upgrade picker, score, HUD, menus

## Rules

- Read move, aim and dart input through `Controls`, never `Input` directly.
- Every menu must call `grab_focus()` when it opens. Pausing and overlay focus go through `_sync_overlays()` in `main.gd`.
- Godot 4.8's default `ui_accept` has no gamepad button. `project.godot` overrides it to add A / Cross; keep that override.
- Gameplay nodes go under `World`, which pauses. `Main` keeps running so it can unpause.
- Dart hits use a swept check, not physics overlap, because the dart moves 15 px per tick.
- Conventional Commits.
