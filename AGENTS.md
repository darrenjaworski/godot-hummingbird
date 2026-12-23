# AGENTS.md

Hummingbird is a controller-first 2D twin-stick arena game. Godot 4.8, GL Compatibility, GDScript only. Read `DESIGN.md` before changing gameplay, and `ROADMAP.md` for what is next. Tick items off in `ROADMAP.md` as they land, and record settled decisions in `DESIGN.md`.

## Commands

- Run: `godot --path .`
- After a fresh clone or a new `class_name`: `godot --headless --path . --import`
- Test: `tests/run.sh` runs every `tests/*_test.tscn` at once, in about 20 seconds (passes only if it prints `EVERY TEST PASSED`)
- Jump to a wave: `godot --path . -- --wave=6` starts there with one random upgrade per wave skipped. Never recorded as a best run, and ignored in release builds

The smoke test covers the whole game and the boss test covers the mantis fight. Both drive the main scene with synthetic gamepad events. They can't judge feel, rumble or real hardware; those need a person with a controller.

## Layout

- `scripts/autoload/controls.gd`: gameplay input, active device, button prompts
- `scripts/autoload/feel.gd`: rumble, shake, hit-stop
- `scripts/autoload/sfx.gd`: plays sounds by name; set in-game volumes here
- `scripts/autoload/music.gd`: two synced music layers; percussion follows kill chains. See `assets/SOUNDS.md`
- `scripts/autoload/save.gd`: best run and settings in `user://save.cfg`. Tests must set `Save.path` first so they don't touch the real save
- Quit through `Music.quit_game()`, never `get_tree().quit()`: it stops the audio first, so nothing is reported as leaked
- `scripts/tutorial.gd`: playable first-run lesson; replay it from "How to play" on the title screen
- `scripts/title.gd`: title screen, the first scene
- `scripts/settings_toggles.gd`: volume sliders and switches shared by the title and pause menu
- `scripts/player.gd`: movement, dart, aim assist, health
- `scripts/bird.gd`: the player's look only; the hitbox is on `player.gd`
- `assets/raw/`: generated originals, ignored by Godot. Cropped game versions go in `assets/sprites/`
- `scripts/feather_burst.gd`: the feathers on death; the fall itself is `Bird.die()`
- `scripts/hud_icons.gd`: health flowers and dart feathers, drawn in code
- `scripts/enemy.gd`: moth and shielded beetle, and the base for other enemies (override `_move` and `_is_guarded`)
- `scripts/wasp.gd`: the charging wasp
- `scripts/mantis.gd`: the boss. Its body is a sprite; the wing cases and claws are drawn in code. `scripts/boss_bar.gd` shows its health
- `scripts/upgrades.gd`: upgrade names and text; their effects are in `player.gd`
- `scripts/main.gd`: waves, upgrade picker, score, HUD, menus

## Building for Mac

`godot --headless --path . --export-release macOS build/Hummingbird.zip` makes a universal app (Apple silicon and Intel). `build/` is not committed. It needs the 4.8 macOS export template in `~/Library/Application Support/Godot/export_templates/4.8.stable/`.

- The app is signed ad hoc, not notarized, so other people's Macs block it until they allow it in System Settings > Privacy & Security.
- Bump the version in both `project.godot` and `export_presets.cfg`.
- `tools/make_icon.gd` renders `assets/icon.png` from the game's own art.
- To check a build's contents: `godot --main-pack path/to/Hummingbird.app/Contents/Resources/Hummingbird.pck res://scenes/main.tscn`.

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

## Generating sound

Natural sounds (whooshes, impacts, ambience) come from the ElevenLabs MCP server. Sounds that need an exact pitch (pops, chimes) are synthesized in code: edit a recipe in `tools/synth_sounds.py`, then run `python3 tools/synth_sounds.py NAME`. Most sounds are made this way; `assets/SOUNDS.md` lists the source of each. **ElevenLabs spends the user's credits, so say how many sounds and what they cost, and ask before generating.** This overrides the server's own advice that sound effects need no confirmation.

Setup, once per machine: `claude mcp add --scope user --transport http elevenlabs https://api.elevenlabs.io/v1/mcp`, then the user signs in through `/mcp`. There is no API key. Don't use the retired local `elevenlabs-mcp` package.

The tools are named `mcp__elevenlabs__*`. For sound effects, use only these:

1. `account_get_usage`: credits left.
2. `creative_generate_in_flow` with `node_type: "sfx"`, `model_id: "eleven_text_to_sound_v3"` and the flow ID from `assets/SOUNDS.md`, so everything stays on one canvas. Add `estimate_only: true` for a free price check, and `generations_count: 3` for takes to choose from.
3. `creative_get_flow_run_status` with the returned session IDs, until `all_completed`. It can take several minutes. Never generate again to retry; that charges twice.
   - For a loop or a set length, use `creative_add_flow_node` with `loop: true` or `duration_seconds` (0.5 to 30), then `creative_run_flow_nodes`.

Prompts: one sound each, one short sentence, say "dry, no reverb, no music", and avoid visual words.

Then, with each finished file's URL (links expire after about a day):

```sh
tools/sound.sh fetch "URL" dart_1       # into assets/raw/sfx/
tools/sound.sh play dart_1 dart_2       # the user picks by ear; agents can't judge sound
tools/sound.sh use dart_1 dart          # trim and level into assets/sfx/dart.wav
tools/sound.sh loop garden_1 garden     # for loops: no trimming; then set edit/loop_mode=2 in its .import
```

Record the prompt, generation IDs and chosen take in `assets/SOUNDS.md`. Don't commit canvas links; they can contain sign-in codes.

## Rules

- Read move, aim and dart input through `Controls`, never `Input` directly.
- Every menu must call `grab_focus()` when it opens. Pausing and overlay focus go through `_sync_overlays()` in `main.gd`.
- Godot 4.8's default `ui_accept` has no gamepad button. `project.godot` overrides it to add A / Cross; keep that override.
- Gameplay nodes go under `World`, which pauses. `Main` keeps running so it can unpause.
- Dart hits use a swept check, not physics overlap, because the dart moves 15 px per tick.
- Conventional Commits.
