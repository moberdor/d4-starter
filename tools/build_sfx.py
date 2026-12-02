import random
import struct
import wave
from math import exp, pi, sin
from pathlib import Path

RATE = 44100
SFX = Path(__file__).resolve().parent.parent / "sfx"


def note(start_hz, end_hz, seconds, decay, overtones=((1, 1.0),)):
    count = int(seconds * RATE)
    samples = []
    phase = 0.0
    for i in range(count):
        hz = start_hz + (end_hz - start_hz) * i / count
        phase += 2 * pi * hz / RATE
        value = sum(loudness * sin(phase * multiple) for multiple, loudness in overtones)
        fade_in = min(1.0, i / (0.004 * RATE))
        fade_out = min(1.0, (count - i) / (0.010 * RATE))
        samples.append(value * exp(-i / RATE / decay) * fade_in * fade_out)
    return samples


def noise(seconds, decay, softness, rng):
    count = int(seconds * RATE)
    samples = []
    smoothed = 0.0
    for i in range(count):
        smoothed += softness * (rng.uniform(-1, 1) - smoothed)
        fade_in = min(1.0, i / (0.004 * RATE))
        fade_out = min(1.0, (count - i) / (0.010 * RATE))
        samples.append(smoothed * exp(-i / RATE / decay) * fade_in * fade_out)
    return samples


def mix(*layers):
    length = max(int(start * RATE) + len(samples) for samples, start, _ in layers)
    out = [0.0] * length
    for samples, start, gain in layers:
        offset = int(start * RATE)
        for i, sample in enumerate(samples):
            out[offset + i] += sample * gain
    return out


def normalize(samples, peak):
    loudest = max(abs(sample) for sample in samples)
    return [sample * peak / loudest for sample in samples]


def save(name, samples):
    SFX.mkdir(exist_ok=True)
    frames = b"".join(struct.pack("<h", int(max(-1.0, min(1.0, s)) * 32767)) for s in samples)
    with wave.open(str(SFX / f"{name}.wav"), "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(frames)


def build_turn():
    blip = note(330, 440, 0.07, decay=0.03, overtones=((1, 1.0), (2, 0.2)))
    return normalize(blip, 0.3)


def build_eat():
    bell = ((1, 1.0), (2, 0.35), (3, 0.12))
    chime = mix(
        (note(659, 659, 0.45, decay=0.12, overtones=bell), 0.00, 1.0),
        (note(880, 880, 0.45, decay=0.12, overtones=bell), 0.06, 0.9),
        (note(1319, 1319, 0.55, decay=0.16, overtones=bell), 0.12, 0.8),
    )
    return normalize(chime, 0.6)


def build_die():
    rng = random.Random(4)
    fall = note(330, 70, 0.8, decay=0.35, overtones=((1, 1.0), (2, 0.5), (3, 0.25)))
    thump = noise(0.25, decay=0.07, softness=0.12, rng=rng)
    return normalize(mix((fall, 0.0, 1.0), (thump, 0.0, 1.4)), 0.7)


SOUNDS = {
    "turn": build_turn,
    "eat": build_eat,
    "die": build_die,
}


def main():
    for name, build in SOUNDS.items():
        samples = build()
        save(name, samples)
        print(f"Wrote sfx/{name}.wav ({len(samples) / RATE:.2f} s)")


if __name__ == "__main__":
    main()