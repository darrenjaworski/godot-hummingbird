# Sounds

One row per sound: what it is, how it was made, and which take is in the game. Raw takes are in `assets/raw/sfx/`; game versions are in `assets/sfx/`.

ElevenLabs flow for this game: `Fr1cg3BCMzWldlLG3FEF`

| Sound | Source | Prompt or script | Takes | In game |
| --- | --- | --- | --- | --- |
| Night garden: breeze | ElevenLabs `eleven_text_to_sound_v3` | Quiet night garden ambience, soft distant crickets, light breeze through leaves, steady and even, no birds, no music (30 s loop) | `night_garden_1` | Yes, layered by `tools/mix_ambience.py` |
| Night garden: crickets | ElevenLabs `eleven_text_to_sound_v3` | Field crickets chirping gently at night, soft high-pitched steady trill, a few near and many far, calm, no wind, no birds (30 s loop, prompt influence 0.5) | `crickets_1` | Yes, same mix |
| Dart whoosh | ElevenLabs `eleven_text_to_sound_v3` | Short airy whoosh of a tiny bird darting past very fast, soft feather flutter, dry, no reverb, no music (0.6 s) | `dart_whoosh_1`, `dart_whoosh_2` | Take 2: `tools/sound.sh use dart_whoosh_2 dart 0.08` |
| Wall bounce | ElevenLabs `eleven_text_to_sound_v3` | Small soft body bouncing off leafy hedge, quick springy tap with a light leaf rustle, close-mic, dry (0.5 s) | `bounce_1`, `bounce_2` | No, the coded one was preferred |
| Shield clink | ElevenLabs `eleven_text_to_sound_v3` | Sharp thin beak glancing off a hard beetle shell, bright short clink with a hollow tick, close-mic, dry (0.5 s) | `shield_1`, `shield_2` | No, the coded one was preferred |
| Hurt | ElevenLabs `eleven_text_to_sound_v3` | Tiny bird struck, soft dull thump with a burst of ruffled feathers and one short startled chirp, close-mic, dry (0.7 s) | `hurt_1`, `hurt_2` | No, the coded one was preferred |
| Mantis hiss | ElevenLabs `eleven_text_to_sound_v3` | Large insect hissing a threat, dry raspy rising hiss with a faint chitin rattle, close-mic, no music (0.8 s) | `mantis_hiss_1`, `mantis_hiss_2` | Take 1 |
| Mantis slash | ElevenLabs `eleven_text_to_sound_v3` | Fast heavy blade slash through air, sharp immediate swish with a hard serrated edge, close-mic, dry, no music (0.5 s) | `mantis_slash_1`, `mantis_slash_2` | Take 1 |
| Mantis crunch | ElevenLabs `eleven_text_to_sound_v3` | Sharp needle punching through a thick insect shell, crisp crunchy crack with a low thump, close-mic, dry (0.5 s) | `mantis_crunch_1`, `mantis_crunch_2` | Take 2 |
| `bounce`, `recharge`, `kill`, `shield`, `hurt`, `death`, `wasp`, `wave_clear`, `upgrade` | Code | `tools/synth_sounds.py` | n/a | Yes |

To use a take instead of a coded sound, delete `assets/sfx/NAME.wav` and run `tools/sound.sh use TAKE NAME`. Remove its recipe from `tools/synth_sounds.py` too, or the script will overwrite it. Raw takes come out very quiet; the scripts level them.

## Music

"Moonlit Garden", 16 bars at 80 BPM (exactly 48 seconds), C major pentatonic so kill chains stay in tune with it. Written and rendered by `tools/compose_music.py` (`uv run tools/compose_music.py`).

To replace it with a Logic Pro version: import the four MIDI files from `assets/raw/music/` at 80 BPM, choose instruments, and bounce two files of exactly 16 bars: pads, melody and bass together as `garden`, and percussion alone as `garden_percussion`. Bounce with the second cycle pass so reverb tails wrap around. Convert both to OGG over the files in `assets/music/`, and don't run the script again afterwards, because it overwrites them.
