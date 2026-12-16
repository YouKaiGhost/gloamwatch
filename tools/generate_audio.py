#!/usr/bin/env python3
"""Generate the original, dependency-free synth audio used by Gloamwatch."""

from __future__ import annotations

import math
import random
import struct
import wave
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "assets" / "audio"
RATE = 22050
RNG = random.Random(735021)


def write_wav(name: str, samples: list[float]) -> None:
    OUTPUT.mkdir(parents=True, exist_ok=True)
    path = OUTPUT / name
    with wave.open(str(path), "wb") as wav:
        wav.setnchannels(2)
        wav.setsampwidth(2)
        wav.setframerate(RATE)
        frames = bytearray()
        for value in samples:
            sample = max(-0.96, min(0.96, value))
            packed = struct.pack("<h", int(sample * 32767))
            frames.extend(packed)
            frames.extend(packed)
        wav.writeframes(frames)
    print(f"wrote {path.relative_to(ROOT)} ({len(samples) / RATE:.2f}s)")


def envelope(t: float, duration: float, attack: float, release: float) -> float:
    return min(1.0, t / max(attack, 0.001), (duration - t) / max(release, 0.001), 1.0)


def make_ambient() -> list[float]:
    duration = 18.0
    samples: list[float] = []
    chords = [
        (55.0, 82.41, 110.0, 164.81),
        (49.0, 73.42, 98.0, 146.83),
        (65.41, 98.0, 130.81, 196.0),
        (58.27, 87.31, 116.54, 174.61),
    ]
    noise = 0.0
    total = int(RATE * duration)
    for i in range(total):
        t = i / RATE
        chord_index = int(t // 4.5) % len(chords)
        local = t % 4.5
        fade = min(1.0, local / 0.7, (4.5 - local) / 0.7)
        frequencies = chords[chord_index]
        tone = 0.0
        for index, frequency in enumerate(frequencies):
            tone += math.sin(2.0 * math.pi * frequency * t + index * 0.41) * (0.42 / (index + 1))
        noise = noise * 0.995 + RNG.uniform(-1.0, 1.0) * 0.005
        wind = math.sin(2.0 * math.pi * (0.085 + 0.018 * math.sin(t * 0.31)) * t)
        bell_t = t % 6.0
        bell = 0.0
        if bell_t < 1.8:
            bell_env = math.exp(-bell_t * 2.2)
            bell = bell_env * (
                math.sin(2.0 * math.pi * 392.0 * bell_t)
                + 0.38 * math.sin(2.0 * math.pi * 587.33 * bell_t)
            )
        value = (tone * 0.035 + noise * 0.025 + wind * 0.014 + bell * 0.012) * fade
        # A soft crossfade at the seam keeps the loop from clicking.
        seam = min(1.0, t / 0.22, (duration - t) / 0.22)
        samples.append(value * seam)
    return samples


def tone(
    duration: float,
    frequency_start: float,
    frequency_end: float,
    amplitude: float,
    wave_shape: str = "sine",
    harmonics: tuple[tuple[int, float], ...] = (),
    noise: float = 0.0,
) -> list[float]:
    samples: list[float] = []
    total = int(RATE * duration)
    phase = 0.0
    for i in range(total):
        t = i / RATE
        ratio = t / duration
        frequency = frequency_start + (frequency_end - frequency_start) * ratio
        phase += 2.0 * math.pi * frequency / RATE
        if wave_shape == "saw":
            value = (phase / math.pi) % 2.0 - 1.0
        elif wave_shape == "triangle":
            value = 2.0 * abs(2.0 * ((phase / (2.0 * math.pi)) % 1.0) - 1.0) - 1.0
        else:
            value = math.sin(phase)
        for multiplier, weight in harmonics:
            value += weight * math.sin(phase * multiplier)
        env = envelope(t, duration, min(0.035, duration * 0.18), min(0.12, duration * 0.48))
        noise_value = RNG.uniform(-1.0, 1.0) * noise
        samples.append((value + noise_value) * amplitude * env)
    return samples


def make_chord(notes: tuple[float, ...], duration: float, amplitude: float) -> list[float]:
    layers = [tone(duration, note, note * 0.995, amplitude / len(notes), harmonics=((2, 0.12),)) for note in notes]
    return [sum(layer[i] for layer in layers) for i in range(len(layers[0]))]


def main() -> None:
    write_wav("sea_breath.wav", make_ambient())
    write_wav("shot.wav", tone(0.13, 620.0, 245.0, 0.19, "triangle", ((2, 0.18),), 0.012))
    write_wav("collect.wav", tone(0.24, 520.0, 1110.0, 0.23, "sine", ((2, 0.35), (3, 0.12))))
    write_wav("pulse.wav", tone(0.55, 180.0, 780.0, 0.25, "sine", ((2, 0.22),), 0.04))
    write_wav("hurt.wav", tone(0.28, 190.0, 88.0, 0.22, "saw", ((2, 0.15),), 0.025))
    write_wav("level.wav", make_chord((523.25, 659.25, 783.99), 0.62, 0.2))
    write_wav("boss.wav", tone(0.9, 72.0, 44.0, 0.3, "saw", ((2, 0.27), (3, 0.08)), 0.03))
    write_wav("dash.wav", tone(0.22, 900.0, 280.0, 0.16, "triangle", ((2, 0.16),), 0.07))


if __name__ == "__main__":
    main()
