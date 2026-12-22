# /// script
# requires-python = ">=3.10"
# dependencies = ["numpy", "soundfile"]
# ///
"""Compose "Moonlit Garden": MIDI parts for Logic Pro and a rendered version for the game.

Run: uv run tools/compose_music.py
Writes assets/raw/music/*.mid and assets/music/garden.ogg + garden_percussion.ogg.
Overwrites its own files. 16 bars at 80 BPM is exactly 48 seconds. Every effect
is circular, so tails wrap into the start and the loop has no seam.
"""
import pathlib
import struct

import numpy as np
import soundfile as sf

ROOT = pathlib.Path(__file__).resolve().parent.parent / "assets"
RATE, BPM, BARS = 44100, 80, 16
BEAT = 60 / BPM
N = round(BARS * 4 * BEAT * RATE)
rng = np.random.default_rng(7)

# --- The score. Notes are (beat, midi note, length in beats, velocity 0-1). ---
C, AM, F, G, EM, G6, DM = (
    (36, (55, 60, 62, 64)), (33, (57, 60, 64, 67)), (41, (55, 57, 60, 64)), (43, (55, 60, 62, 67)),
    (40, (55, 59, 62, 67)), (43, (55, 59, 62, 64)), (38, (57, 60, 62, 65)))
CHORDS = [C, AM, F, G, C, EM, F, G6, AM, EM, F, C, AM, F, DM, G]
# Melody stays in C major pentatonic, the scale the kill pops climb.
MELODY = [
    [(0, 76), (.75, 79), (1.5, 81), (2.5, 79)], [(0, 76), (1, 74), (1.5, 72), (3, 69)],
    [(0, 72), (.75, 74), (1.5, 76), (2.5, 81)], [(0, 79), (1.5, 74), (3, 74), (3.5, 76)],
    [(0, 76), (.75, 79), (1.5, 81), (2.5, 84)], [(0, 79), (.75, 76), (1.5, 74), (2.5, 76)],
    [(0, 81), (.75, 79), (1.5, 76), (2.5, 72)], [(0, 74), (1.5, 79)],
    [(0, 84), (1, 81), (1.5, 79), (3, 76)], [(0, 79), (1.5, 76), (2.5, 74)],
    [(0, 72), (.5, 76), (1, 79), (1.5, 81), (2.5, 84)], [(0, 79), (2, 76)],
    [(0, 84), (.75, 81), (1.5, 79), (2.5, 81)], [(0, 76), (.75, 79), (1.5, 81), (3, 72)],
    [(0, 74), (.75, 76), (1.5, 79), (2.5, 81)], [(0, 79), (1.5, 74), (3.25, 74)],
]
pads, bass, melody, drums = [], [], [], []
for bar, (root, chord) in enumerate(CHORDS):
    at = bar * 4
    pads += [(at, n, 4, 0.6) for n in chord]
    bass += [(at, root, 1.4, 0.8), (at + 1.5, root + 12, 0.45, 0.45), (at + 2.5, root, 1.2, 0.65)]
    melody += [(at + b, n, 0.75, 0.85 if b == 0 else 0.7) for b, n in MELODY[bar]]
    # A quiet rocking figure under the tune keeps it moving.
    melody += [(at + b, chord[i], 0.5, 0.28) for b, i in ((.5, 1), (1, 3), (2, 2), (3, 3), (3.5, 1))]
    drums += [(at + i / 2, 70, 0.2, 0.6 if i % 2 else 0.35) for i in range(8)]
    drums += [(at, 36, 0.4, 0.85), (at + 2.5, 36, 0.4, 0.6)]
    drums += [(at + 1, 77, 0.2, 0.55), (at + 3, 76, 0.2, 0.6)]
    if bar % 8 == 7:
        drums += [(at + 3.25, 77, 0.2, 0.4), (at + 3.5, 76, 0.2, 0.5), (at + 3.75, 76, 0.2, 0.6)]


# --- MIDI ---
def varlen(value):
    out = [value & 0x7F]
    while value := value >> 7:
        out.insert(0, value & 0x7F | 0x80)
    return bytes(out)


def write_midi(name, notes, channel=0):
    ppq, events = 480, []
    for beat, note, length, vel in notes:
        events.append((round(beat * ppq), 1, bytes([0x90 | channel, note, round(vel * 127)])))
        events.append((round((beat + length) * ppq), 0, bytes([0x80 | channel, note, 0])))
    label = f"Garden {name}".encode()
    track = b"\0\xff\x03" + varlen(len(label)) + label
    track += b"\0\xff\x51\x03" + round(60e6 / BPM).to_bytes(3, "big") + b"\0\xff\x58\x04\x04\x02\x18\x08"
    now = 0
    for tick, _, data in sorted(events):
        track += varlen(tick - now) + data
        now = tick
    track += varlen(max(BARS * 4 * ppq - now, 0)) + b"\xff\x2f\0"
    (ROOT / f"raw/music/garden_{name}.mid").write_bytes(
        b"MThd" + struct.pack(">IHHH", 6, 0, 1, ppq) + b"MTrk" + struct.pack(">I", len(track)) + track)


# --- Sound ---
def hz(note):
    return 440 * 2 ** ((note - 69) / 12)


def place(bus, start, sound, pan=0.0):
    """Add a mono sound, wrapping past the end back to the start."""
    index = (round(start * RATE) + np.arange(len(sound))) % N
    bus[index, 0] += sound * np.cos((pan + 1) * np.pi / 4)
    bus[index, 1] += sound * np.sin((pan + 1) * np.pi / 4)


def time(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def convolve(bus, impulse):
    padded = np.zeros((N, 2))
    padded[:len(impulse)] = impulse
    return np.fft.irfft(np.fft.rfft(bus, axis=0) * np.fft.rfft(padded, axis=0), N, axis=0)


def reverb(bus, seconds, wet):
    t = time(seconds)
    tail = rng.normal(size=(len(t), 2)) * np.exp(-t * 6 / seconds)[:, None]
    # Darken the tail so it stays soft.
    kernel = np.hanning(24)
    tail = np.stack([np.convolve(tail[:, c], kernel / kernel.sum(), "same") for c in (0, 1)], axis=1)
    return bus + wet * convolve(bus, tail / np.sqrt((tail ** 2).sum(axis=0)))


def echo(bus, beats, wet, feedback=0.45):
    out = bus.copy()
    for i in range(1, 6):
        out += wet * feedback ** (i - 1) * np.roll(bus[:, ::-1] if i % 2 else bus, round(i * beats * BEAT * RATE), axis=0)
    return out


def pad(note, length):
    hold = length * BEAT
    t = time(hold + 2.2)
    env = np.clip(t / 1.3, 0, 1) ** 1.5 * np.clip((hold + 2.2 - t) / 2.2, 0, 1) ** 1.5
    out = np.zeros_like(t)
    for detune in (-0.06, 0.0, 0.07):
        for h in range(1, 7):
            out += np.sin(2 * np.pi * hz(note + detune) * h * t + rng.uniform(0, 6.28)) / h ** 1.9
    return out * env


def kalimba(note):
    t = time(1.8)
    f = hz(note)
    out = np.sin(2 * np.pi * f * t) * np.exp(-t * 3.6)
    out += 0.25 * np.sin(2 * np.pi * 2 * f * t) * np.exp(-t * 7)
    out += 0.18 * np.sin(2 * np.pi * 5.4 * f * t) * np.exp(-t * 28)
    return out * np.clip(t / 0.002, 0, 1)


def soft_bass(note, length):
    hold = length * BEAT
    t = time(hold + 0.3)
    env = np.clip(t / 0.02, 0, 1) * np.exp(-t * 0.9) * np.clip((hold + 0.3 - t) / 0.3, 0, 1)
    return (np.sin(2 * np.pi * hz(note) * t) + 0.35 * np.sin(4 * np.pi * hz(note) * t)) * env


def drum(note):
    if note == 36:
        t = time(0.35)
        return np.sin(2 * np.pi * (48 * t + 1.6 * (1 - np.exp(-t * 28)))) * np.exp(-t * 13) * np.clip(t / 0.003, 0, 1)
    if note == 70:
        t = time(0.09)
        hiss = np.diff(rng.normal(size=len(t) + 2), n=2)
        return 0.13 * hiss * np.clip(t / 0.015, 0, 1) * np.exp(-t * 55)
    t = time(0.16)
    f = 880 if note == 76 else 659
    return 0.5 * (np.sin(2 * np.pi * f * t) + 0.4 * np.sin(2 * np.pi * f * 2.7 * t)) * np.exp(-t * 42) * np.clip(t / 0.001, 0, 1)


def bus():
    return np.zeros((N, 2))


for folder in ("raw/music", "music"):
    (ROOT / folder).mkdir(parents=True, exist_ok=True)
for name, notes in (("pads", pads), ("melody", melody), ("bass", bass)):
    write_midi(name, notes)
write_midi("percussion", drums, channel=9)

pad_bus, tune_bus, bass_bus, drum_bus = bus(), bus(), bus(), bus()
for i, (beat, note, length, vel) in enumerate(pads):
    place(pad_bus, beat * BEAT, vel * pad(note, length), (-0.6, 0.25, -0.2, 0.6)[i % 4])
for beat, note, _, vel in melody:
    place(tune_bus, beat * BEAT, vel * kalimba(note), np.clip((note - 74) / 20, -0.5, 0.5))
for beat, note, length, vel in bass:
    place(bass_bus, beat * BEAT, vel * soft_bass(note, length))
for beat, note, _, vel in drums:
    place(drum_bus, beat * BEAT, vel * drum(note), {36: 0, 70: 0.35, 76: -0.3, 77: -0.45}[note])

# A slow swell; whole cycles per loop keep it seamless.
swell = 1 + 0.15 * np.sin(2 * np.pi * 6 * np.arange(N) / N)
pad_bus = reverb(pad_bus * swell[:, None], 3.0, 0.5)
tune_bus = reverb(echo(tune_bus, 0.75, 0.3), 2.2, 0.35)
drum_bus = reverb(drum_bus, 1.0, 0.18)


def level(part, target_db):
    return part * 10 ** (target_db / 20) / np.sqrt((part ** 2).mean())


main = level(pad_bus, -25) + level(tune_bus, -23) + level(bass_bus, -26)
percussion = level(drum_bus, -28)
gain = 10 ** (-2 / 20) / np.abs(main + percussion).max()
gain = min(gain, 1.6)
for name, part in (("garden", main), ("garden_percussion", percussion)):
    part = part * gain
    # Written in chunks: libsndfile can crash on one long Vorbis write.
    with sf.SoundFile(ROOT / f"music/{name}.ogg", "w", RATE, 2, format="OGG", subtype="VORBIS") as file:
        for start in range(0, N, 4096):
            file.write(part[start:start + 4096].astype(np.float32))
    back, _ = sf.read(ROOT / f"music/{name}.ogg")
    step = np.abs(np.diff(part, axis=0)).max()
    print(f"{name}: {len(back) / RATE:.3f}s peak {20 * np.log10(np.abs(back).max()):.1f} dB "
          f"rms {10 * np.log10((back ** 2).mean()):.1f} dB seam step {np.abs(back[0] - back[-1]).max():.4f} (largest normal step {step:.4f})")
