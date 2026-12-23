# Hummingbird: design

## The idea

Left stick moves, right stick aims, one button darts. The dart is both the dodge and the only attack. It is invulnerable, passes through enemies and kills what it touches. Darts are limited, but a kill refunds one, so good players chain through a crowd and careless ones get stranded in it.

## Rules

- Two charges, each recharging in 0.9 s. A kill refunds one.
- Darts bounce off walls. A bounce doesn't extend the dart.
- Clear every enemy to end a wave, then pick one of three upgrades. Picks stack. Each wave is larger and faster.
- Shielded enemies turn slowly, deflect darts from the front and die from behind.
- Wasps line up a visible path, charge down it, then rest. Their stinger deflects head-on darts during the charge.
- Every sixth wave is the mantis. Darts bounce off it except from behind while its back is open, just after it sweeps its claws. It takes six hits, and each one refunds the dart. Below half health it sweeps twice. A few moths join in, so there is always something to dart at.
- Three health. The only healing is the Nectar upgrade, which costs a pick and is offered only when hurt. A hit gives one second of invulnerability.
- Enemies fade in harmlessly before they become dangerous.
- Tuning values are exported on the player, enemy and main scenes. Change them in the inspector.

## Controller principles

- Every screen works without a mouse.
- Dart presses are buffered for 0.1 s.
- With the right stick released, aim holds briefly, then follows movement.
- Text must be readable on a Steam Deck screen.
- Aim assist bends a dart towards an enemy already near the aim line. Sticks only.
- Rumble and screen shake can be turned off.
- Losing the controller pauses the game.

## Decisions

- **Theme: a hummingbird in a moonlit garden.** Enemies are insects. Hummingbirds eat them, which is why kills refund darts. Prompts are in `assets/PROMPTS.md`.
- **No gun.** The dart is the only attack. A gun would let players avoid choosing a dart line.
- **Darts bounce off walls.** Banking a shot is a way to line up a chain.
- **Aim follows movement** when the right stick is centered, after a 0.25 s hold. Playtested and kept.
- **Single player only.** No co-op.
- **Runs are roguelite.** Clear a wave, pick an upgrade, go again. Beating the first mantis, on wave 6, wins the run; you can stop there or keep going until you die.
- **Platforms:** PC and Mac with a controller, and Steam Deck. No web version.

The test for new ideas, upgrades included: does it make choosing a dart line more interesting?

What comes next, and what is still undecided, is in [ROADMAP.md](ROADMAP.md).
