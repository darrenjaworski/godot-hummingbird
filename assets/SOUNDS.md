# Sounds

One row per sound: what it is, how it was made, and which take is in the game. Raw takes are in `assets/raw/sfx/`; game versions are in `assets/sfx/`.

ElevenLabs flow for this game: `Fr1cg3BCMzWldlLG3FEF`

| Sound | Source | Prompt or script | Takes | In game |
| --- | --- | --- | --- | --- |
| Dart whoosh | ElevenLabs `eleven_text_to_sound_v3` | Short airy whoosh of a tiny bird darting past very fast, soft feather flutter, dry, no reverb, no music | `H8XdLmRWVJ6qf3xUVvgj`, `Kil8yWAKMSGaw8q8CoTc`, `PwpZdwSQIHPyMzK10TTd` | Not chosen yet |
| `dart`, `bounce`, `recharge`, `kill`, `shield`, `hurt`, `death`, `wasp`, `wave_clear`, `upgrade` | Code | `tools/synth_sounds.py` | n/a | Yes |

The ElevenLabs whooshes, plus one `eleven_text_to_sound_v2` test (`i42ybChRUUriCfxKabmF`), were still pending minutes after they were requested. Check them before paying for more.

## Music

"Moonlit Garden", 16 bars at 80 BPM (exactly 48 seconds), C major pentatonic so kill chains stay in tune with it. Written and rendered by `tools/compose_music.py` (`uv run tools/compose_music.py`).

To replace it with a Logic Pro version: import the four MIDI files from `assets/raw/music/` at 80 BPM, choose instruments, and bounce two files of exactly 16 bars: pads, melody and bass together as `garden`, and percussion alone as `garden_percussion`. Bounce with the second cycle pass so reverb tails wrap around. Convert both to OGG over the files in `assets/music/`, and don't run the script again afterwards, because it overwrites them.

## Planned

- **ElevenLabs:** night garden loop, and possibly richer versions of `dart`, `bounce`, `shield` and `hurt`
