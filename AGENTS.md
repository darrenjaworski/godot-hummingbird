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

## Generating art

Images come from Nous-hosted models through the Hermes CLI install in `~/.hermes/hermes-agent`. **Every image is billed to the user's Nous account, so ask before generating, and say how many.**

- Model: GPT Image 2.6 Sunburst (`openai/gpt-image-2.6/sunburst/text-to-image`). Chosen for transparent backgrounds and reference images. Fallback: Nano Banana 3 (`google/nano-banana-3`).
- The user's Hermes default is `krea-3`. The script picks its model per call; don't change the Hermes config.
- Other models, prices and options: `~/.hermes/hermes-agent/tools/image_generation_catalog.py`.

One-time setup. Hermes doesn't ship `fal-client`, so keep a copy here and leave the Hermes install alone:

```sh
uv pip install --python ~/.hermes/hermes-agent/venv/bin/python --target .tools/fal fal-client==0.14.1
```

Steps:

1. Add a `## name.png` section to `assets/PROMPTS.md`.
2. Generate into `assets/raw/`. It never overwrites; use `_v2` and so on. Pass the approved bird as the style reference for sprites:
   `PYTHONPATH=.tools/fal ~/.hermes/hermes-agent/venv/bin/python tools/generate_image.py enemy_chaser square assets/raw/player_body_v2.png`
3. Crop and resize a sprite (absolute paths, then width in pixels):
   `godot --headless -s tools/prepare_sprite.gd -- "$PWD/assets/raw/in.png" "$PWD/assets/sprites/out.png" 256`
4. Import, then set `mipmaps/generate=true` in the new `.import` file.
5. Look at it at 48 pixels on the arena color. Generate one image at a time: parallel requests get rate-limited (HTTP 429), and waiting 2.5 minutes was not enough to clear it. Some viewers show a glow around transparent sprites that isn't there in the game.

Sprites face right and are seen from directly above.

## Rules

- Read move, aim and dart input through `Controls`, never `Input` directly.
- Every menu must call `grab_focus()` when it opens. Pausing and overlay focus go through `_sync_overlays()` in `main.gd`.
- Godot 4.8's default `ui_accept` has no gamepad button. `project.godot` overrides it to add A / Cross; keep that override.
- Gameplay nodes go under `World`, which pauses. `Main` keeps running so it can unpause.
- Dart hits use a swept check, not physics overlap, because the dart moves 15 px per tick.
- Conventional Commits.
