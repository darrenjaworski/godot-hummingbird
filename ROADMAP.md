# Hummingbird: roadmap

What's done, what's next and what's undecided. The rules and settled decisions are in [DESIGN.md](DESIGN.md).

**Now:** balance the later waves (milestone 2).

## 1. Feel: done

- [x] Move, aim and dart, tuned on a real controller
- [x] Wall bounces, aim assist, buffered presses, rumble

## 2. A full run: in progress

- [x] Waves, with an upgrade pick between them
- [x] Moth, beetle and wasp
- [x] Seven upgrades, including Nectar for healing
- [ ] Record a few real runs: wave reached, and what ended the run
- [ ] Balance the later waves. After wave 3 they get more crowded but not more varied. Ideas: spawn faster, shift the mix towards beetles and wasps, shorten the wasp's warning.
- [ ] Decide on healing: is Nectar enough, or should clearing a wave restore a flower?

## 3. Presentation: in progress

- [x] Hummingbird, enemy and garden art
- [x] Sound effects, and music with percussion that follows kill chains
- [x] Title screen, best run, saved settings and volume sliders
- [x] Death animation
- [x] Playable tutorial with hold-to-skip
- [x] Mac build
- [ ] Linux build, tested on a Steam Deck
- [x] Night garden ambience
- [ ] Choose between the coded and ElevenLabs takes of `dart`, `bounce`, `shield` and `hurt`; see `assets/SOUNDS.md`
- [ ] Optional: a Logic Pro version of the music, from the MIDI files in `assets/raw/music/`

## 4. Release: not started

- [ ] Windows build
- [ ] Notarize the Mac app so it opens without a warning. Needs a paid Apple Developer membership.
- [ ] Choose a license, or keep all rights reserved
- [ ] Store page on itch.io or Steam

## Open questions

- **Does a run ever end?** It's endless today. A boss around wave 10 would give players something to beat.
- **Does anything carry over between runs?** Leaning no: keep every run fresh unless players want a reason to come back.

## Not planned

- Web version
- Co-op
- A gun
- Full screen and smoother motion on high-refresh screens: offered and declined on 2026-12-22. Full screen may need another look for the Steam Deck.
