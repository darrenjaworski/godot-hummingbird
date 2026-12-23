# /// script
# dependencies = ["numpy", "soundfile"]
# ///
"""Layer the raw breeze and crickets loops into assets/sfx/night_garden.ogg.

    uv run tools/mix_ambience.py

Needs ffmpeg to decode the MP3s. Overwrites its output.
"""
import io
import pathlib
import subprocess

import numpy as np
import soundfile as sf

ROOT = pathlib.Path(__file__).resolve().parent.parent
RATE = 44100
PEAK_DB = -3.0
# File, lowest frequency kept (removes rumble), loudness (RMS dB before leveling).
LAYERS = [("night_garden_1", 250.0, -28.0), ("crickets_1", 1200.0, -29.0)]


def load(name):
    raw = ROOT / "assets/raw/sfx" / f"{name}.mp3"
    wav = subprocess.run(
        ["ffmpeg", "-v", "error", "-nostdin", "-i", str(raw), "-ac", "2", "-ar", str(RATE),
         "-c:a", "pcm_f32le", "-f", "wav", "-"], check=True, capture_output=True).stdout
    return sf.read(io.BytesIO(wav))[0]


def high_pass(x, cutoff):
    # Filtering the whole loop at once wraps around, so the seam stays clean.
    spectrum = np.fft.rfft(x, axis=0)
    freq = np.fft.rfftfreq(len(x), 1 / RATE)
    gain = (freq / cutoff) ** 4 / (1 + (freq / cutoff) ** 4)
    return np.fft.irfft(spectrum * gain[:, None], n=len(x), axis=0)


def db(value):
    return 20 * np.log10(max(value, 1e-9))


def rms(x):
    return np.sqrt(np.mean(x ** 2))


tracks = []
for name, cutoff, level in LAYERS:
    x = high_pass(load(name), cutoff)
    print(f"{name}: raw {db(rms(x)):.1f} dB after filtering")
    tracks.append(x * 10 ** (level / 20) / rms(x))
assert len({len(t) for t in tracks}) == 1, "layers must be the same length to loop together"
mix = sum(tracks)
mix *= 10 ** (PEAK_DB / 20) / np.abs(mix).max()

out = ROOT / "assets/sfx/night_garden.ogg"
# libsndfile can crash on one long Vorbis write, so write in small pieces.
with sf.SoundFile(out, "w", RATE, 2, format="OGG", subtype="VORBIS") as f:
    for i in range(0, len(mix), 4096):
        f.write(mix[i:i + 4096])
seam = np.abs(mix[0] - mix[-1]).max()
step = np.abs(np.diff(mix, axis=0)).max()
print(f"{out.name}: {len(mix) / RATE:.2f}s, RMS {db(rms(mix)):.1f} dB, seam step {seam:.3f} (largest inside {step:.3f})")
