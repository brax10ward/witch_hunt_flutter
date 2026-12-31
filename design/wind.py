"""Makes the wind that hides the sound of people moving. It loops seamlessly.

Needs numpy, soundfile and ffmpeg. Run from the project folder.
"""
import subprocess

import numpy as np
import soundfile as sf

SR, SECONDS = 44100, 26
N = SR * SECONDS
rng = np.random.default_rng(1692)
freq = np.fft.rfftfreq(N, 1 / SR)


def noise(shape):
    """Random sound with this spectrum. Its end always meets its beginning."""
    x = np.fft.irfft(shape * np.exp(1j * rng.uniform(0, 2 * np.pi, len(freq))), N)
    return x / x.std()


def drift(slowest, fastest):
    """A slow, uneven rise and fall between 0 and 1."""
    x = noise(((freq >= slowest) & (freq <= fastest)).astype(float))
    return 0.5 + 0.5 * np.tanh(x)


def band(centre, width):
    return np.exp(-0.5 * (np.log2(np.maximum(freq, 1) / centre) / width) ** 2)


gust = drift(0.04, 0.28)
rumble = noise(band(130, 0.9))
body = noise(band(420, 0.75)) * (0.35 + 0.65 * gust)
hiss = noise(band(2300, 0.8)) * (0.12 + 0.55 * gust**2)
howl = sum(noise(band(f, 0.045)) * drift(0.06, 0.4) ** 2 * gust for f in (505, 640, 815))
x = 0.55 * rumble + body + 0.32 * hiss + 0.42 * howl
x *= 0.45 + 0.55 * gust

# Start in the quietest moment, where a player's tiny gap won't be noticed.
level = np.convolve(np.r_[x, x[: SR // 2]] ** 2, np.ones(SR // 2), "valid")[:N]
x = np.roll(x, -int(np.argmin(level)) - SR // 4)

sf.write("/tmp/wind.wav", (x / np.abs(x).max() * 0.8).astype("float32"), SR)
# Phones don't let a web page turn a sound down, so the file itself is quiet.
subprocess.run(
    "ffmpeg -v error -y -i /tmp/wind.wav -af loudnorm=I=-29:TP=-9:LRA=11 -ar 44100 -ac 1 -b:a 64k "
    "-map_metadata -1 assets/voice/wind.mp3".split(),
    check=True,
)
