"""Synthesize the game's coded sounds into assets/sfx/. Standard library only.

Usage: python3 tools/synth_sounds.py [NAME ...]   (no names: all of them)
Overwrites its own files, so tweak a recipe and run it again. To replace a
sound with a recording, delete its recipe here first.
Pitched sounds stay in C major pentatonic so they agree with rising kill pops.
"""
import array
import math
import pathlib
import random
import sys
import wave

RATE = 44100
PEAK = 10 ** (-3 / 20)
OUT = pathlib.Path(__file__).resolve().parent.parent / "assets/sfx"
TAU = math.tau


def render(seconds, fn):
    return [fn(i / RATE) for i in range(int(seconds * RATE))]


def mix(*parts):
    """Each part is (start seconds, gain, samples)."""
    out = [0.0] * max(int(start * RATE) + len(s) for start, _, s in parts)
    for start, gain, samples in parts:
        offset = int(start * RATE)
        for i, v in enumerate(samples):
            out[offset + i] += gain * v
    return out


def glide(seconds, freq, amp):
    """Sine whose frequency follows freq(t), without phase jumps."""
    phase, out = 0.0, []
    for i in range(int(seconds * RATE)):
        t = i / RATE
        phase += TAU * freq(t) / RATE
        out.append(math.sin(phase) * amp(t))
    return out


def noise(seconds, center, amp, q=0.6, seed=1):
    """Band-passed noise; center(t) moves the band."""
    rng, low, band, out = random.Random(seed), 0.0, 0.0, []
    for i in range(int(seconds * RATE)):
        t = i / RATE
        f = 2 * math.sin(math.pi * min(center(t), RATE / 7) / RATE)
        low += f * band
        band += f * (rng.uniform(-1, 1) - low - q * band)
        out.append(band * amp(t))
    return out


def decay(rate, attack=0.002):
    return lambda t: min(t / attack, 1.0) * math.exp(-t * rate)


def bell(freq, seconds, rate):
    env = decay(rate, 0.004)
    return render(seconds, lambda t: env(t) * (
        math.sin(TAU * freq * t) + 0.3 * math.exp(-t * rate) * math.sin(TAU * freq * 2 * t)
        + 0.12 * math.exp(-t * rate * 2) * math.sin(TAU * freq * 3.01 * t)))


def dart():
    n = 0.22
    swell = lambda t: math.sin(math.pi * (t / n) ** 0.6) ** 2
    flutter = lambda t: 0.8 + 0.2 * math.sin(TAU * 48 * t)
    return noise(n, lambda t: 800 + 2600 * math.sin(math.pi * (t / n) ** 0.7),
                 lambda t: swell(t) * flutter(t))


def bounce():
    leaves = [(0.028 * i, 0.7 ** i, noise(0.06, lambda t: 2600, decay(70), 0.9, i + 2)) for i in range(4)]
    return mix((0, 0.9, glide(0.14, lambda t: 110 + 90 * math.exp(-t * 40), decay(32))), *leaves)


def recharge():
    return bell(1046.5, 0.22, 20)


def kill():
    pop = glide(0.2, lambda t: 523.25 * (1 - 0.45 * math.exp(-t * 90)), decay(24))
    return mix((0, 1.0, pop), (0, 0.25, bell(1046.5, 0.16, 32)),
               (0, 0.35, noise(0.02, lambda t: 3000, decay(220, 0.0005))))


def shield():
    partials = [(1568, 1.0, 14), (2489, 0.6, 18), (3729, 0.35, 24), (5274, 0.18, 34)]
    ring = render(0.32, lambda t: min(t / 0.001, 1) * sum(
        a * math.exp(-t * r) * math.sin(TAU * f * t) for f, a, r in partials))
    return mix((0, 1.0, ring), (0, 0.4, noise(0.02, lambda t: 4500, decay(200, 0.0005))))


def hurt():
    env = decay(11)
    tone = glide(0.34, lambda t: 110 + 240 * math.exp(-t * 12), lambda t: 1.0)
    body = [math.tanh(2.2 * v) * env(i / RATE) for i, v in enumerate(tone)]
    return mix((0, 0.8, body), (0, 0.5, noise(0.12, lambda t: 900, decay(30))))


def wasp():
    n = 0.45
    swell = lambda t: math.sin(math.pi * min(t / n, 1.0)) ** 0.7
    buzz = glide(n, lambda t: 150 + 130 * (t / n) ** 2, lambda t: 1.0)
    return [math.tanh(3 * v) * swell(i / RATE) * (0.75 + 0.25 * math.sin(TAU * 31 * i / RATE))
            for i, v in enumerate(buzz)]


def death():
    notes = [1046.5, 880.0, 783.99, 659.26, 523.25]
    fall = [(0.16 * i + 0.02 * i * i, 0.8 - 0.08 * i, bell(f, 0.9, 5)) for i, f in enumerate(notes)]
    flutter = noise(0.7, lambda t: 2400 - 2300 * t, lambda t: math.exp(-t * 4) * (0.6 + 0.4 * math.sin(TAU * (22 - 14 * t) * t)))
    return mix((0, 0.5, hurt()), (0.02, 0.7, flutter), *fall)


def wave_clear():
    notes = [523.25, 659.26, 783.99, 1046.5]
    return mix(*[(0.09 * i, 0.8, bell(f, 0.75, 6)) for i, f in enumerate(notes)])


def upgrade():
    notes = [783.99, 1046.5, 1318.5, 1568.0]
    return mix(*[(0.05 * i, 0.7, bell(f, 0.5, 9)) for i, f in enumerate(notes)])


RECIPES = {f.__name__: f for f in (dart, bounce, recharge, kill, shield, hurt, death, wasp, wave_clear, upgrade)}

unknown = set(sys.argv[1:]) - RECIPES.keys()
if unknown:
    sys.exit(f"No recipe for {', '.join(sorted(unknown))}. Choose from: {', '.join(RECIPES)}")
OUT.mkdir(parents=True, exist_ok=True)
for name in sys.argv[1:] or RECIPES:
    samples = RECIPES[name]()
    fade = int(0.008 * RATE)
    for i in range(fade):
        samples[-1 - i] *= i / fade
    scale = PEAK / max(abs(v) for v in samples)
    data = array.array("h", (int(v * scale * 32767) for v in samples))
    if sys.byteorder == "big":
        data.byteswap()
    with wave.open(str(OUT / f"{name}.wav"), "wb") as file:
        file.setparams((1, 2, RATE, 0, "NONE", ""))
        file.writeframes(data.tobytes())
    print(f"{name}: {len(samples) / RATE:.2f}s")
