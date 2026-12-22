# Dart: design

## The idea

Left stick moves, right stick aims, one button darts. The dart is both the dodge and the only attack. It is invulnerable, passes through enemies and kills what it touches. Darts are limited, but a kill refunds one, so good players chain through a crowd and careless ones get stranded in it.

## Rules

- Two charges, each recharging in 0.9 s. A kill refunds one.
- Three health. A hit gives one second of invulnerability.
- Enemies fade in harmlessly before they become dangerous.
- Tuning values are exported on the player, enemy and main scenes. Change them in the inspector.

## Controller principles

- Every screen works without a mouse.
- Dart presses are buffered for 0.1 s.
- Aim holds its last direction when the right stick is released.
- Aim assist bends a dart towards an enemy already near the aim line. Sticks only.
- Rumble and screen shake can be turned off.
- Losing the controller pauses the game.

## Milestones

1. **Feel (now).** One gray-box room, one enemy. Tune on a real controller until moving around is fun by itself.
2. **Pressure.** Waves, two more enemy types that ask for different dart angles, a chain bonus.
3. **Presentation.** Art, sound, title screen, saved settings and high score.

## Open questions

- Should there also be a gun on the right stick? Starting without one keeps the dart central.
- Should darting into a wall stop, slide or bounce? It slides now.
- Local co-op: `Controls` would need to read each device separately.
