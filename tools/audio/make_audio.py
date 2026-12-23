#!/usr/bin/env python3
"""Synthesises the game's effects and the music's intensity layers.

    python3 tools/audio/make_audio.py [effects|layers]

Needs numpy, and ffmpeg for the layers. Every sound is made from oscillators
and noise with a fixed seed, so a run always writes the same audio.

The layers are written against the Sound Lab compositions beside them: each
reads its song's tempo and bass line, so it is in time and in key with the
track it plays over, and comes out exactly as long, so both loop together.
"""
import json
import subprocess
import sys
import tempfile
import wave
from pathlib import Path

import numpy as np

AUDIO = Path(__file__).resolve().parents[2] / "assets" / "audio"
RATE = 44100
noise = np.random.default_rng(734)


def seconds(length):
    return np.arange(int(length * RATE)) / RATE


def hz(note):
    return 440.0 * 2.0 ** ((note - 69) / 12.0)


def fall(t, rate):
    return np.exp(-t * rate)


def attack(t, length=0.004):
    return np.minimum(1.0, t / length)


def sweep(t, start, end, rate):
    """A sine whose pitch falls (or climbs) from start to end."""
    pitch = end + (start - end) * np.exp(-t * rate)
    return np.sin(2 * np.pi * np.cumsum(pitch) / RATE)


def low(signal, cutoff):
    """A gentle low pass, by spectrum: there is no scipy here to ask."""
    spectrum = np.fft.rfft(signal)
    f = np.fft.rfftfreq(len(signal), 1 / RATE)
    return np.fft.irfft(spectrum / np.sqrt(1 + (f / cutoff) ** 4), len(signal))


def high(signal, cutoff):
    return signal - low(signal, cutoff)


def hiss(t):
    return noise.uniform(-1, 1, len(t))


def bell(t, pitch, ring=5.0, bright=1.0):
    return (
        np.sin(2 * np.pi * pitch * t) * fall(t, ring)
        + 0.45 * bright * np.sin(2 * np.pi * pitch * 2.0 * t) * fall(t, ring * 1.6)
        + 0.25 * bright * np.sin(2 * np.pi * pitch * 3.01 * t) * fall(t, ring * 2.6)
    )


def saw(t, pitch, detune=0.004):
    total = np.zeros(len(t))
    for offset in (-detune, 0.0, detune):
        total += 2.0 * ((t * pitch * (1 + offset) + offset * 40) % 1.0) - 1.0
    return total / 3.0


def echo(signal, delay, feedback, taps):
    out = signal.copy()
    step = int(delay * RATE)
    for tap in range(1, taps + 1):
        if step * tap < len(out):
            out[step * tap :] += signal[: len(out) - step * tap] * feedback**tap
    return out


def write_wav(path, signal, peak=0.85):
    signal = signal / max(1e-9, np.max(np.abs(signal))) * peak
    tail = min(len(signal), int(0.006 * RATE))
    signal[..., -tail:] *= np.linspace(1, 0, tail)
    with wave.open(str(path), "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes((signal * 32767).astype("<i2").tobytes())


# ---- Effects ----------------------------------------------------------------

# D major pentatonic, the combat theme's key: pickups play a tune over it.
PENTATONIC = [74, 76, 78, 81, 83, 86, 88, 90, 93, 95, 98, 100]


def effects():
    t = seconds(0.075)
    write_wav(AUDIO / "shot.wav", (sweep(t, 1500, 260, 60) + 0.35 * high(hiss(t), 3000) * fall(t, 90)) * fall(t, 48) * attack(t, 0.001))

    t = seconds(0.26)
    thump = sweep(t, 330, 62, 34) * fall(t, 15)
    crackle = low(hiss(t), 2600) * fall(t, 26)
    write_wav(AUDIO / "kill.wav", np.tanh(2.0 * thump + 1.1 * crackle) * attack(t, 0.001))

    t = seconds(0.75)
    boom = sweep(t, 260, 40, 16) * fall(t, 5.5)
    debris = low(hiss(t), 1500) * fall(t, 8)
    shine = bell(t, hz(62), 6) * 0.35
    write_wav(AUDIO / "elite.wav", np.tanh(2.2 * boom + 1.4 * debris) + shine)

    t = seconds(3.0)
    boom = sweep(t, 190, 27, 5) * fall(t, 1.5)
    body = low(hiss(t), 900) * fall(t, 1.9)
    crack = high(hiss(t), 1200) * fall(t, 18)
    after = sum(np.where(t > at, low(hiss(t), 700) * np.exp(-np.maximum(t - at, 0) * 9), 0) for at in (0.22, 0.41, 0.67))
    ring = bell(t, hz(38), 1.4) * 0.5
    write_wav(AUDIO / "boss-down.wav", np.tanh(2.4 * boom + 1.8 * body + 0.8 * crack + 1.0 * after) + ring)

    t = seconds(0.55)
    horn = low(saw(t, hz(38)) + saw(t, hz(39)) * 0.8 + saw(t, hz(26)), 900)
    write_wav(AUDIO / "boss.wav", np.tanh(1.8 * horn) * attack(t, 0.012) * fall(t, 5))

    for index, note in enumerate(PENTATONIC):
        t = seconds(0.22)
        write_wav(AUDIO / f"core-{index}.wav", bell(t, hz(note), 17, 0.6) * attack(t, 0.002))

    # Each chain tier is a bigger chord, arriving faster.
    chords = [[62, 66, 69], [62, 66, 69, 74], [62, 69, 74, 78], [62, 69, 74, 78, 81], [50, 62, 69, 74, 78, 81, 86]]
    for tier, chord in enumerate(chords, 1):
        t = seconds(0.75 + tier * 0.12)
        out = np.zeros(len(t))
        for step, note in enumerate(chord):
            at = int(step * (0.055 - tier * 0.006) * RATE)
            s = t[: len(t) - at]
            out[at:] += (low(saw(s, hz(note)), 3400) * 0.5 + bell(s, hz(note + 12), 4)) * fall(s, 4.4) * attack(s, 0.004)
        write_wav(AUDIO / f"chain-{tier}.wav", echo(out, 0.127, 0.35, 3))

    t = seconds(0.6)
    bend = np.cumsum(0.72 + 0.28 * fall(t, 6)) / RATE
    drop = low(sum(2 * ((bend * hz(note)) % 1.0) - 1 for note in (50, 53, 57)), 1500)
    write_wav(AUDIO / "chain-lost.wav", (drop + sweep(t, 300, 70, 5) * 1.5) * fall(t, 6) * attack(t, 0.004))

    t = seconds(0.11)
    write_wav(AUDIO / "graze.wav", (high(hiss(t), 4200) * 0.8 + np.sin(2 * np.pi * (2600 + 9000 * t) * t) * 0.5) * fall(t, 34) * attack(t, 0.004))

    t = seconds(1.0)
    rise = np.sin(2 * np.pi * np.cumsum(220 + 660 * (t / 0.45).clip(0, 1) ** 2) / RATE) * (t < 0.45) * (t / 0.45)
    ready = np.zeros(len(t))
    at = int(0.42 * RATE)
    s = t[: len(t) - at]
    ready[at:] = bell(s, hz(86), 5) + bell(s, hz(93), 5) * 0.7
    write_wav(AUDIO / "surge-ready.wav", rise * 0.35 + ready)

    t = seconds(2.0)
    suck = high(hiss(t), 900) * np.clip(t / 0.16, 0, 1) ** 3 * (t < 0.16)
    s = np.maximum(t - 0.16, 0)
    on = t >= 0.16
    slam = on * sweep(s, 420, 34, 9) * fall(s, 2.4)
    wash = on * low(hiss(t), 2400) * fall(s, 3.4)
    chord = on * sum(low(saw(t, hz(note)), 2600) for note in (38, 50, 57, 62, 66)) * fall(s, 2.6)
    write_wav(AUDIO / "surge.wav", np.tanh(2.0 * slam + 0.9 * wash + 0.5 * chord + 0.7 * suck))

    t = seconds(0.5)
    out = np.zeros(len(t))
    for step, note in enumerate((74, 78, 81, 86)):
        at = int(step * 0.055 * RATE)
        s = t[: len(t) - at]
        out[at:] += bell(s, hz(note), 9)
    write_wav(AUDIO / "pickup.wav", out)

    t = seconds(0.5)
    hit = sweep(t, 240, 48, 22) * fall(t, 9)
    grind = low(hiss(t), 1900) * fall(t, 11)
    alarm = np.sign(np.sin(2 * np.pi * 196 * t)) * fall(t, 9) * 0.25
    write_wav(AUDIO / "hurt.wav", np.tanh(2.6 * hit + 1.6 * grind) + alarm)


# ---- Music layers -----------------------------------------------------------


class Song:
    def __init__(self, name):
        source = json.loads((AUDIO / f"{name}.sindrisong").read_text())
        self.sixteenth = 60.0 / source["bpm"] / 4.0
        self.length = exact_length(AUDIO / f"{name}.ogg")
        bass = sorted(source["tracks"][0], key=lambda n: n["start"])
        self.bars = round(self.length / RATE / (self.sixteenth * 16))
        # Each bar's root is the bass note that opens it.
        self.roots = []
        for bar in range(self.bars):
            opening = [n["pitch"] for n in bass if n["start"] <= bar * 16]
            self.roots.append(opening[-1] % 12)
        scale = [(source["key"] + step) % 12 for step in (0, 2, 4, 5, 7, 9, 11)]
        natural = {n["pitch"] % 12 for track in source["tracks"][:3] for n in track}
        # A tense song borrows the minor scale; the notes it uses say so.
        if (source["key"] + 3) % 12 in natural and (source["key"] + 4) % 12 not in natural:
            scale = [(source["key"] + step) % 12 for step in (0, 2, 3, 5, 7, 8, 10)]
        self.scale = scale
        self.left = np.zeros(self.length + RATE * 3)
        self.right = np.zeros(self.length + RATE * 3)

    def chord(self, bar):
        """Root, third and fifth of the bar's chord, inside the scale."""
        root = self.roots[bar % self.bars]
        if root not in self.scale:
            return [root, root + 7, root + 12]
        at = self.scale.index(root)
        third = (self.scale[(at + 2) % 7] - root) % 12
        fifth = (self.scale[(at + 4) % 7] - root) % 12
        return [root, root + third, root + fifth]

    def put(self, sixteenth, sound, gain=1.0, pan=0.0):
        at = int(round(sixteenth * self.sixteenth * RATE))
        self.left[at : at + len(sound)] += sound * gain * (1 - max(0, pan))
        self.right[at : at + len(sound)] += sound * gain * (1 + min(0, pan))

    def write(self, name, peak):
        # Whatever rings past the end rings over the start: it is a loop.
        for side in (self.left, self.right):
            side[: RATE * 3] += side[self.length :]
        out = np.tanh(np.stack([self.left, self.right], 1)[: self.length] * 1.1)
        out = out / np.max(np.abs(out)) * peak
        with tempfile.TemporaryDirectory() as folder:
            raw = Path(folder) / "layer.wav"
            with wave.open(str(raw), "wb") as file:
                file.setnchannels(2)
                file.setsampwidth(2)
                file.setframerate(RATE)
                file.writeframes((out * 32767).astype("<i2").tobytes())
            subprocess.run(
                ["ffmpeg", "-v", "error", "-y", "-i", raw, "-map_metadata", "-1", "-fflags", "+bitexact",
                 "-flags", "+bitexact", "-c:a", "libvorbis", "-q:a", "3", AUDIO / name],
                check=True,
            )
        assert exact_length(AUDIO / name) == self.length, f"{name} would drift against its song"


def exact_length(path):
    raw = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", path, "-f", "s16le", "-ac", "1", "-"], check=True, capture_output=True
    ).stdout
    return len(raw) // 2


def kit():
    t = seconds(0.34)
    kick = np.tanh(2.2 * sweep(t, 190, 46, 32) * fall(t, 10)) * attack(t, 0.001)
    t = seconds(0.26)
    snare = (high(hiss(t), 1300) * fall(t, 18) + sweep(t, 260, 170, 20) * fall(t, 22) * 0.7) * attack(t, 0.001)
    t = seconds(0.06)
    hat = high(hiss(t), 7000) * fall(t, 70)
    t = seconds(0.24)
    ride = high(hiss(t), 6000) * fall(t, 15)
    t = seconds(0.5)
    tom = sweep(t, 180, 74, 12) * fall(t, 7)
    return kick, snare, hat, ride, tom


def drive(song):
    """Drums and an octave bass: the floor under a chain."""
    kick, snare, hat, ride, tom = kit()
    for bar in range(song.bars):
        base = bar * 16
        fill = bar % 8 == 7
        for step in (0, 6, 8, 10) if bar % 2 else (0, 8, 11):
            song.put(base + step, kick, 0.95)
        for step in (4, 12):
            song.put(base + step, snare, 0.55, 0.06)
        for step in range(16):
            song.put(base + step, hat, 0.20 if step % 4 == 2 else 0.09, 0.35 if step % 2 else -0.25)
        for step in (2, 6, 10, 14):
            song.put(base + step, ride, 0.10, 0.3)
        if fill:
            for step in range(12, 16):
                song.put(base + step, tom, 0.45, (step - 13.5) * 0.3)
        root = song.chord(bar)[0] % 12 + 36
        for step in range(16):
            if step % 4 == 0:
                continue  # leave the beat to the kick
            t = seconds(song.sixteenth * 0.9)
            note = root + (12 if step % 4 == 2 else 0)
            song.put(base + step, low(saw(t, hz(note)), 700) * fall(t, 9) * attack(t), 0.34)


def fire(song, dark=False):
    """Arpeggio, offbeat stabs and a line on top: the chain is burning."""
    order = [0, 1, 2, 3, 2, 1, 2, 3, 4, 3, 2, 1, 2, 3, 4, 5]
    contour = [4, None, None, 3, None, None, 2, None, 3, None, None, None, 2, None, 1, None]
    for bar in range(song.bars):
        base = bar * 16
        root, third, fifth = song.chord(bar)
        tones = [root, third, fifth, root + 12, third + 12, fifth + 12]
        for step in range(16):
            t = seconds(0.30)
            note = 60 + tones[order[step]] - 12 * (root > 7)
            pluck = low(saw(t, hz(note + 12)), 3200) * fall(t, 15) * attack(t, 0.003)
            song.put(base + step, pluck, 0.17, 0.5 if step % 2 else -0.5)
            song.put(base + step + 3, pluck, 0.06, -0.5 if step % 2 else 0.5)
        for step in (2, 6, 10, 14):
            t = seconds(song.sixteenth * 1.4)
            stab = sum(low(saw(t, hz(48 + tone)), 1700) for tone in tones[:3])
            song.put(base + step, stab * fall(t, 10) * attack(t), 0.13)
        if bar % 4 >= 2 or dark:
            for step, degree in enumerate(contour):
                if degree is None:
                    continue
                t = seconds(song.sixteenth * 3.6)
                wobble = 1 + 0.004 * np.sin(2 * np.pi * 5.5 * t) * np.minimum(1, t * 4)
                pitch = hz(60 + tones[degree] + (0 if dark else 12) - 12 * (root > 7))
                phase = np.cumsum(pitch * wobble) / RATE
                line = low(2 * (phase % 1.0) - 1 + np.sign(np.sin(np.pi * phase)) * 0.4, 2800)
                line *= attack(t, 0.015) * fall(t, 2.6)
                song.put(base + step, line, 0.20)
                song.put(base + step + 3, line, 0.07, 0.6)


def layers():
    song = Song("corridor")
    drive(song)
    song.write("corridor-drive.ogg", 0.8)
    song = Song("corridor")
    fire(song)
    song.write("corridor-fire.ogg", 0.7)
    song = Song("last-signal")
    drive(song)
    fire(song, dark=True)
    song.write("last-signal-fire.ogg", 0.8)


if __name__ == "__main__":
    which = sys.argv[1] if len(sys.argv) > 1 else "all"
    if which in ("effects", "all"):
        effects()
    if which in ("layers", "all"):
        layers()
