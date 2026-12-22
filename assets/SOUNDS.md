# Sounds

One row per sound: what it is, how it was made, and which take is in the game. Raw takes are in `assets/raw/sfx/`; game versions are in `assets/sfx/`.

ElevenLabs flow for this game: `Fr1cg3BCMzWldlLG3FEF`

| Sound | Source | Prompt or script | Takes | In game |
| --- | --- | --- | --- | --- |
| Dart whoosh | ElevenLabs `eleven_text_to_sound_v3` | Short airy whoosh of a tiny bird darting past very fast, soft feather flutter, dry, no reverb, no music | `H8XdLmRWVJ6qf3xUVvgj`, `Kil8yWAKMSGaw8q8CoTc`, `PwpZdwSQIHPyMzK10TTd` | Not chosen yet |
| `dart`, `bounce`, `recharge`, `kill`, `shield`, `hurt`, `wasp`, `wave_clear`, `upgrade` | Code | `tools/synth_sounds.py` | n/a | Yes |

The ElevenLabs whooshes, plus one `eleven_text_to_sound_v2` test (`i42ybChRUUriCfxKabmF`), were still pending minutes after they were requested. Check them before paying for more.

## Planned

- **ElevenLabs:** night garden loop, and possibly richer versions of `dart`, `bounce`, `shield` and `hurt`
