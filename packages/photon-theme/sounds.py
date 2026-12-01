#!/usr/bin/env python3
"""Photon's sound theme, synthesised here: no samples, nothing recorded.

One voice throughout, to match the look: a clear, slightly glassy tone with a
fast attack and a clean decay, a soft low thump under the events that carry
weight, and a dry tick for the smallest ones. Everything stays in D minor
pentatonic (D F G A C), so sounds that follow each other never clash.
Rising means arrival, success or connection; falling means leaving, removal
or failure; a repeated note asks for attention.

Written as 16 bit mono WAV, which the sound theme specification allows next
to Ogg, so the package builds with Python alone.
"""
import math
import random
import struct

RATE = 48000
# D minor pentatonic over three octaves.
D3, A3, D4, F4, G4, A4, C5, D5, F5, G5, A5, C6, D6, F6, A6 = (
    146.83, 220.00, 293.66, 349.23, 392.00, 440.00, 523.25, 587.33,
    698.46, 783.99, 880.00, 1046.50, 1174.66, 1396.91, 1760.00)


def _env(i, n, attack):
    """Fast linear attack, then nothing: the decay is in the voice."""
    return min(1.0, i / attack) if attack else 1.0


def glass(buf, at, freq, dur, gain=1.0, bright=1.0):
    """The main voice: a sine with a little frequency modulation that dies
    away faster than the note, so it starts glassy and ends pure."""
    start, n = int(at * RATE), int(dur * RATE)
    attack = int(0.004 * RATE)
    w = 2 * math.pi * freq / RATE
    for i in range(n):
        t = i / RATE
        decay = math.exp(-t * 5.5 / dur)
        mod = bright * 1.6 * math.exp(-t * 28) * math.sin(w * 3.5 * i)
        s = math.sin(w * i + mod) + 0.22 * decay * math.sin(2 * w * i)
        buf[start + i] += gain * 0.8 * decay * _env(i, n, attack) * s


def pad(buf, at, freq, dur, gain=1.0):
    """A soft held tone with a slow swell, for the session sounds."""
    start, n = int(at * RATE), int(dur * RATE)
    w = 2 * math.pi * freq / RATE
    for i in range(n):
        x = i / n
        shape = math.sin(math.pi * x) ** 1.5
        s = math.sin(w * i) + 0.5 * math.sin(w * 1.003 * i + 1.0) + 0.18 * math.sin(2 * w * i)
        buf[start + i] += gain * 0.3 * shape * s


def thump(buf, at, gain=1.0, top=96.0, dur=0.16):
    """A low thump: a sine falling an octave."""
    start, n = int(at * RATE), int(dur * RATE)
    phase = 0.0
    for i in range(n):
        x = i / n
        phase += 2 * math.pi * top * (1 - 0.5 * x) / RATE
        buf[start + i] += gain * 0.9 * math.exp(-x * 5) * min(1.0, i / 96) * math.sin(phase)


def tick(buf, at, gain=1.0, tone=2400.0, dur=0.02):
    """A dry tick: a very short burst of filtered noise on a high sine."""
    rng = random.Random(int(at * 1000) + int(tone))
    start, n = int(at * RATE), int(dur * RATE)
    low = 0.0
    w = 2 * math.pi * tone / RATE
    for i in range(n):
        low += 0.35 * (rng.uniform(-1, 1) - low)
        x = i / n
        buf[start + i] += gain * 0.6 * math.exp(-x * 7) * (0.6 * low + 0.5 * math.sin(w * i))


def sweep(buf, at, dur, gain=1.0, start_cut=0.5, end_cut=0.02):
    """Noise through a closing filter: something being emptied."""
    rng = random.Random(7)
    start, n = int(at * RATE), int(dur * RATE)
    low = 0.0
    for i in range(n):
        x = i / n
        cut = start_cut * (end_cut / start_cut) ** x
        low += cut * (rng.uniform(-1, 1) - low)
        buf[start + i] += gain * 1.4 * math.sin(math.pi * min(1.0, x * 6) / 2) * (1 - x) ** 1.5 * low


def render(length, events, echo=0.0, peak=0.7):
    """Events onto a buffer, an optional single echo, normalised, as WAV."""
    n = int(length * RATE)
    buf = [0.0] * (n + RATE)            # room for tails; cut below
    for fn, *args in events:
        fn(buf, *args)
    if echo:
        d = int(0.11 * RATE)
        for i in range(d, n):
            buf[i] += echo * buf[i - d]
    buf = buf[:n]
    fade = int(0.012 * RATE)
    for i in range(fade):
        buf[n - 1 - i] *= i / fade
    top = max(1e-9, max(abs(s) for s in buf))
    k = peak / top
    data = b"".join(struct.pack("<h", int(max(-1.0, min(1.0, s * k)) * 32767)) for s in buf)
    return (b"RIFF" + struct.pack("<I", 36 + len(data)) + b"WAVEfmt "
            + struct.pack("<IHHIIHH", 16, 1, 1, RATE, RATE * 2, 2, 16) + b"data" + struct.pack("<I", len(data)) + data)


def _notes(seq, step, dur, gain=1.0, bright=1.0, at=0.0):
    return [(glass, at + i * step, f, dur, gain, bright) for i, f in enumerate(seq)]


def _ring(pattern, period, repeats):
    """A short figure repeated, for the sounds that keep asking."""
    out = []
    for r in range(repeats):
        out += _notes(pattern, 0.13, 0.32, at=r * period)
    return out


# name -> (length in seconds, events, echo, peak). Names are those of the
# freedesktop sound naming specification and the ones Plasma's own theme has.
SOUNDS = {
    # Session.
    "desktop-login": (2.6, [(thump, 0.0, 0.9), (pad, 0.0, D3, 2.4, 0.9), (pad, 0.25, A3, 2.1, 0.6)]
                      + _notes([D4, A4, D5, A5], 0.17, 1.5, 0.8), 0.28, 0.75),
    "desktop-logout": (2.0, [(pad, 0.0, D3, 1.9, 0.9)] + _notes([A5, D5, A4, D4], 0.17, 1.2, 0.8)
                       + [(thump, 0.62, 0.7)], 0.28, 0.75),
    "service-login": (0.7, _notes([D5, A5], 0.09, 0.5, 0.9), 0.2, 0.6),
    "service-logout": (0.7, _notes([A5, D5], 0.09, 0.5, 0.9), 0.2, 0.6),
    "theme-demo": (1.1, _notes([D5, A5, D6], 0.11, 0.8, 0.9), 0.25, 0.7),
    # Dialogs and the bell.
    "bell": (0.35, _notes([A5], 0, 0.33), 0.0, 0.6),
    "bell-window-system": (0.35, _notes([A5], 0, 0.33), 0.0, 0.6),
    "dialog-information": (0.5, _notes([A5, D6], 0.08, 0.4), 0.15, 0.62),
    "dialog-question": (0.55, _notes([A5, C6], 0.10, 0.42), 0.15, 0.62),
    "dialog-warning": (0.6, [(tick, 0.0, 0.7)] + _notes([F5, F5], 0.14, 0.4, 1.0, 1.4), 0.12, 0.68),
    "dialog-warning-auth": (0.6, [(tick, 0.0, 0.7)] + _notes([F5, F5], 0.14, 0.4, 1.0, 1.4), 0.12, 0.68),
    "dialog-error": (0.7, [(thump, 0.0, 0.8)] + _notes([D5, A4], 0.12, 0.5, 1.0, 1.8), 0.12, 0.72),
    "dialog-error-serious": (0.85, [(thump, 0.0, 0.9)] + _notes([D5, A4, F4], 0.12, 0.5, 1.0, 1.8), 0.12, 0.74),
    "dialog-error-critical": (1.1, [(thump, 0.0, 1.0), (thump, 0.36, 0.8)]
                              + _notes([D5, A4, F4, D4], 0.12, 0.6, 1.0, 2.0), 0.14, 0.78),
    # Messages and notifications.
    "message-new-instant": (0.5, _notes([D6, A5], 0.07, 0.4, 0.9), 0.18, 0.6),
    "message-highlight": (0.55, _notes([D6, A5, D6], 0.07, 0.38, 0.9), 0.18, 0.62),
    "message-attention": (0.7, _notes([A5, A5, D6], 0.10, 0.42, 0.9, 1.2), 0.18, 0.65),
    "message-sent-instant": (0.3, [(tick, 0.0, 0.5)] + _notes([A5], 0.02, 0.26, 0.6, 0.6), 0.0, 0.45),
    "message-contact-in": (0.5, _notes([G5, D6], 0.08, 0.4, 0.8), 0.15, 0.55),
    "message-contact-out": (0.5, _notes([D6, G5], 0.08, 0.4, 0.8), 0.15, 0.55),
    # Hardware.
    "device-added": (0.55, [(tick, 0.0, 0.8)] + _notes([D5, A5], 0.09, 0.42), 0.12, 0.62),
    "device-removed": (0.55, [(tick, 0.0, 0.8)] + _notes([A5, D5], 0.09, 0.42), 0.12, 0.62),
    "media-insert-request": (0.6, _notes([G5, G5], 0.16, 0.4), 0.12, 0.6),
    "power-plug": (0.6, [(thump, 0.0, 0.7)] + _notes([A4, D5], 0.09, 0.45, 0.9), 0.12, 0.62),
    "power-unplug": (0.6, _notes([D5, A4], 0.09, 0.45, 0.9) + [(thump, 0.12, 0.6)], 0.12, 0.62),
    "battery-full": (0.75, _notes([D5, F5, A5], 0.09, 0.5, 0.9), 0.18, 0.6),
    "battery-low": (0.7, _notes([A4, F4], 0.16, 0.48, 1.0, 1.4), 0.12, 0.68),
    "battery-caution": (1.0, [(thump, 0.0, 0.8)] + _notes([A4, F4, D4], 0.16, 0.55, 1.0, 1.6), 0.12, 0.72),
    # Small feedback.
    "audio-volume-change": (0.12, [(tick, 0.0, 0.5, 3000.0, 0.012)] + _notes([D6], 0, 0.1, 0.8, 0.5), 0.0, 0.5),
    "button-pressed": (0.06, [(tick, 0.0, 1.0, 2600.0, 0.03)], 0.0, 0.32),
    "button-pressed-modifier": (0.06, [(tick, 0.0, 1.0, 1900.0, 0.03)], 0.0, 0.32),
    "trash-empty": (0.7, [(sweep, 0.0, 0.6), (thump, 0.34, 0.55, 80.0, 0.2)], 0.0, 0.6),
    "screen-capture": (0.2, [(tick, 0.0, 1.0, 2200.0, 0.03), (tick, 0.07, 0.8, 1600.0, 0.04)], 0.0, 0.5),
    # Outcomes.
    "complete": (0.8, _notes([D5, A5, D6], 0.09, 0.55, 0.9), 0.2, 0.62),
    "complete-media-burn": (0.8, _notes([D5, A5, D6], 0.09, 0.55, 0.9), 0.2, 0.62),
    "completion-success": (0.8, _notes([D5, A5, D6], 0.09, 0.55, 0.9), 0.2, 0.62),
    "completion-partial": (0.7, _notes([D5, A5, G5], 0.10, 0.5, 0.9), 0.18, 0.6),
    "completion-rotation": (0.5, [(tick, 0.0, 0.6)] + _notes([G5, A5], 0.07, 0.38, 0.8), 0.12, 0.55),
    "completion-fail": (0.8, [(thump, 0.18, 0.7)] + _notes([D5, C5, A4], 0.11, 0.5, 1.0, 1.6), 0.14, 0.68),
    "complete-media-error": (0.8, [(thump, 0.18, 0.7)] + _notes([D5, C5, A4], 0.11, 0.5, 1.0, 1.6), 0.14, 0.68),
    "outcome-success": (0.8, _notes([D5, A5, D6], 0.09, 0.55, 0.9), 0.2, 0.62),
    "outcome-failure": (0.8, [(thump, 0.18, 0.7)] + _notes([D5, C5, A4], 0.11, 0.5, 1.0, 1.6), 0.14, 0.68),
    "game-over-winner": (1.3, _notes([D5, F5, A5, D6, A6], 0.10, 0.8, 0.9), 0.25, 0.7),
    "game-over-loser": (1.3, [(thump, 0.4, 0.8)] + _notes([A5, F5, D5, A4, D4], 0.12, 0.7, 1.0, 1.5), 0.2, 0.7),
    # The ones that keep asking.
    "phone-incoming-call": (2.4, _ring([A5, D6, A5, D6], 1.2, 2), 0.2, 0.68),
    "alarm-clock-elapsed": (2.4, _ring([D6, D6, A5], 0.8, 3), 0.2, 0.7),
}


def theme():
    """The sound theme as {relative path: data}."""
    files = {"index.theme": "\n".join([
        "[Sound Theme]", "Name=Photon", "Comment=Nightgrid: one clear voice, synthesised for Photon",
        "Inherits=ocean,freedesktop", "Directories=stereo", "Example=theme-demo", "",
        "[stereo]", "OutputProfile=stereo", ""])}
    for name, (length, events, echo, peak) in SOUNDS.items():
        files[f"stereo/{name}.wav"] = render(length, events, echo, peak)
    return files


if __name__ == "__main__":
    import pathlib
    import sys
    out = pathlib.Path(sys.argv[1])
    for rel, data in theme().items():
        path = out / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data if isinstance(data, bytes) else data.encode())
