#!/usr/bin/env python3
"""Photon's sound theme, synthesised here: no samples, nothing recorded.

Nightgrid is a terminal, so the desktop sounds like a machine being worked
(Roben, 2026-12-01: "terminal-ish cyberpunk inspiration. very tactile
computer sounds"). Four voices, all short and dry:

  clack  a relay or a key switch: a noise snap on a small resonant body
  blip   a square-wave terminal beep, gated hard
  chirp  a run of very short blips, like data going over a line
  glide  a square wave sliding in pitch: something powering up or down
  zap    a burst of static, for what went wrong

Pitches stay in D minor pentatonic (D F G A C) so sounds that follow each
other never clash. Rising means arrival, success or connection; falling
means leaving, removal or failure; a repeated note asks for attention.
Everything passes through a mild bit and sample-rate reduction, which gives
the set its grain.

Written as 16 bit mono WAV, which the sound theme specification allows next
to Ogg, so the package builds with Python alone.
"""
import math
import random
import struct

RATE = 48000
A3, D4, F4, G4, A4, C5, D5, F5, G5, A5, C6, D6, F6, A6 = (
    220.00, 293.66, 349.23, 392.00, 440.00, 523.25, 587.33,
    698.46, 783.99, 880.00, 1046.50, 1174.66, 1396.91, 1760.00)


def _square(phase, freq, duty=0.5):
    """A square wave from its first harmonics, so it does not alias."""
    s, k = 0.0, 1
    top = min(15, int(9000 / freq))
    while k <= top:
        s += math.sin(math.pi * k * duty) * math.cos(k * phase) / k
        k += 1
    return s * 4 / math.pi


def blip(buf, at, freq, dur=0.05, gain=1.0, duty=0.5):
    """A terminal beep: square wave, 1 ms on, held, short release."""
    start, n = int(at * RATE), int(dur * RATE)
    w = 2 * math.pi * freq / RATE
    rel = int(0.012 * RATE)
    for i in range(n + rel):
        env = min(1.0, i / 48) * (1.0 if i < n else math.exp(-(i - n) / (rel / 4)))
        buf[start + i] += gain * 0.42 * env * (1 - 0.25 * min(1.0, i / n)) * _square(w * i, freq, duty)


def glide(buf, at, f0, f1, dur, gain=1.0, duty=0.3):
    """A square wave sliding from f0 to f1."""
    start, n = int(at * RATE), int(dur * RATE)
    phase = 0.0
    for i in range(n):
        x = i / n
        f = f0 * (f1 / f0) ** x
        phase += 2 * math.pi * f / RATE
        env = min(1.0, i / 96) * min(1.0, (n - i) / 480)
        buf[start + i] += gain * 0.30 * env * _square(phase, f, duty)


def clack(buf, at, gain=1.0, body=1900.0, weight=0.5):
    """A relay or a key switch: a 2 ms noise snap, the ring of a small hard
    body, and a short knock underneath (`weight`)."""
    rng = random.Random(int(at * 4800) + int(body))
    start = int(at * RATE)
    n = int(0.045 * RATE)
    w1, w2, w3 = (2 * math.pi * f / RATE for f in (body, body * 1.83, 170.0))
    hp = last = 0.0
    for i in range(n):
        t = i / RATE
        noise = rng.uniform(-1, 1)
        hp = 0.6 * (hp + noise - last)          # high-passed: the snap
        last = noise
        s = (0.9 * hp * math.exp(-t * 1400)
             + 0.55 * math.sin(w1 * i) * math.exp(-t * 260)
             + 0.30 * math.sin(w2 * i) * math.exp(-t * 420)
             + weight * math.sin(w3 * i) * math.exp(-t * 90))
        buf[start + i] += gain * 0.8 * s


def chirp(buf, at, notes, step=0.028, gain=1.0):
    """Data on a line: very short blips one after another."""
    for i, f in enumerate(notes):
        blip(buf, at + i * step, f, step * 0.62, gain * 0.8, 0.25)


def zap(buf, at, dur=0.12, gain=1.0, buzz=110.0):
    """Static: noise chopped by a low square, falling away."""
    rng = random.Random(int(at * 1000) + int(dur * 1000))
    start, n = int(at * RATE), int(dur * RATE)
    low = 0.0
    for i in range(n):
        x = i / n
        low += 0.45 * (rng.uniform(-1, 1) - low)
        gate = 1.0 if math.sin(2 * math.pi * buzz * i / RATE) > -0.2 else 0.15
        buf[start + i] += gain * 0.9 * gate * (1 - x) ** 1.3 * min(1.0, i / 48) * low


def buzz(buf, at, freq, dur=0.11, gain=1.0):
    """A low, narrow pulse: the sound of a refusal."""
    blip(buf, at, freq, dur, gain * 1.1, 0.12)


def render(length, events, peak=0.7, bits=7, hold=3):
    """Events onto a buffer, the grain, normalised, as WAV."""
    n = int(length * RATE)
    buf = [0.0] * (n + RATE)            # room for tails; cut below
    for fn, *args in events:
        fn(buf, *args)
    buf = buf[:n]
    top = max(1e-9, max(abs(s) for s in buf))
    # Grain: hold every sample for `hold` (16 kHz) and round to `bits` bits,
    # mixed under the clean signal so the edges stay sharp.
    steps = 2 ** (bits - 1)
    held = 0.0
    for i in range(n):
        if i % hold == 0:
            held = round(buf[i] / top * steps) / steps * top
        buf[i] = 0.55 * buf[i] + 0.45 * held
    fade = int(0.006 * RATE)
    for i in range(fade):
        buf[n - 1 - i] *= i / fade
    top = max(1e-9, max(abs(s) for s in buf))
    k = peak / top
    data = b"".join(struct.pack("<h", int(max(-1.0, min(1.0, s * k)) * 32767)) for s in buf)
    return (b"RIFF" + struct.pack("<I", 36 + len(data)) + b"WAVEfmt "
            + struct.pack("<IHHIIHH", 16, 1, 1, RATE, RATE * 2, 2, 16) + b"data" + struct.pack("<I", len(data)) + data)


def _blips(seq, step, dur=0.05, gain=1.0, at=0.0, duty=0.5):
    return [(blip, at + i * step, f, dur, gain, duty) for i, f in enumerate(seq)]


def _ring(pattern, period, repeats, step=0.09):
    out = []
    for r in range(repeats):
        out += [(clack, r * period, 0.5, 2400.0, 0.2)] + _blips(pattern, step, 0.06, 1.0, r * period + 0.02)
    return out


_UP = [D5, A5, D6]
_DOWN = [D6, A5, D5]
_FAIL = [(buzz, 0.03, D4, 0.10), (buzz, 0.17, A3, 0.16), (zap, 0.17, 0.16, 0.5)]
_OK = [(clack, 0.0, 0.6)] + _blips(_UP, 0.07, 0.05, 1.0, 0.03)

# name -> (length in seconds, events, peak). Names are those of the
# freedesktop sound naming specification and the ones Plasma's own theme has.
SOUNDS = {
    # Session: the machine comes up, the machine goes down.
    "desktop-login": (1.7, [(clack, 0.0, 1.0, 1500.0, 1.0), (glide, 0.05, 180, 1400, 0.42, 0.55),
                            (chirp, 0.50, [A5, D6, F6, A5, D6, A6, F6, D6], 0.03, 0.7)]
                      + _blips([D5, A5], 0.11, 0.07, 1.0, 0.86) + [(blip, 1.10, D6, 0.20, 1.0), (clack, 1.38, 0.5, 2600.0, 0.2)], 0.75),
    "desktop-logout": (1.3, _blips([D6, A5], 0.11, 0.07) + [(blip, 0.24, D5, 0.14, 1.0),
                            (glide, 0.42, 1200, 140, 0.45, 0.55), (clack, 0.90, 1.0, 1400.0, 1.0)], 0.75),
    "service-login": (0.3, [(clack, 0.0, 0.6)] + _blips([D5, A5], 0.07, 0.05, 1.0, 0.03), 0.6),
    "service-logout": (0.3, _blips([A5, D5], 0.07, 0.05) + [(clack, 0.16, 0.6)], 0.6),
    "theme-demo": (0.75, [(clack, 0.0, 0.8), (chirp, 0.05, [A5, D6, F6, A6, D6], 0.03, 0.7)]
                   + _blips(_UP, 0.08, 0.06, 1.0, 0.26), 0.7),
    # The bell and dialogs.
    "bell": (0.16, [(blip, 0.0, A5, 0.09)], 0.6),
    "bell-window-system": (0.16, [(blip, 0.0, A5, 0.09)], 0.6),
    "dialog-information": (0.3, [(clack, 0.0, 0.5, 2400.0, 0.2)] + _blips([A5, D6], 0.07, 0.05, 1.0, 0.03), 0.62),
    "dialog-question": (0.36, [(clack, 0.0, 0.5, 2400.0, 0.2)] + _blips([A5, C6], 0.09, 0.05, 1.0, 0.03)
                        + [(chirp, 0.21, [C6, D6, F6], 0.026, 0.5)], 0.62),
    "dialog-warning": (0.42, _blips([F5, F5], 0.15, 0.09, 1.0, 0.0, 0.2) + [(clack, 0.0, 0.5)], 0.68),
    "dialog-warning-auth": (0.42, _blips([F5, F5], 0.15, 0.09, 1.0, 0.0, 0.2) + [(clack, 0.0, 0.5)], 0.68),
    "dialog-error": (0.4, [(clack, 0.0, 0.8, 1500.0, 0.9)] + _FAIL, 0.72),
    "dialog-error-serious": (0.55, [(clack, 0.0, 0.8, 1500.0, 0.9)] + _FAIL + [(buzz, 0.36, A3, 0.14)], 0.74),
    "dialog-error-critical": (0.75, [(clack, 0.0, 1.0, 1500.0, 1.0)] + _FAIL
                              + [(buzz, 0.36, A3, 0.12), (buzz, 0.52, A3, 0.18), (zap, 0.52, 0.2, 0.7)], 0.78),
    # Messages and notifications: data arriving.
    "message-new-instant": (0.3, [(chirp, 0.0, [D6, A5, D6, F6], 0.028, 0.8), (blip, 0.14, A5, 0.07)], 0.6),
    "message-highlight": (0.36, [(chirp, 0.0, [D6, A5, D6, F6], 0.028, 0.8)] + _blips([A5, D6], 0.08, 0.06, 1.0, 0.14), 0.62),
    "message-attention": (0.45, _blips([A5, A5, D6], 0.11, 0.07, 1.0, 0.0, 0.25), 0.65),
    "message-sent-instant": (0.16, [(clack, 0.0, 0.6, 2400.0, 0.2), (chirp, 0.02, [A5, D6, A6], 0.024, 0.6)], 0.45),
    "message-contact-in": (0.26, [(chirp, 0.0, [G5, A5, D6], 0.03, 0.8), (blip, 0.11, D6, 0.06)], 0.55),
    "message-contact-out": (0.26, [(chirp, 0.0, [D6, A5, G5], 0.03, 0.8), (blip, 0.11, G5, 0.06)], 0.55),
    # Hardware: something seats, something lets go.
    "device-added": (0.32, [(clack, 0.0, 1.0, 1700.0, 0.8), (chirp, 0.07, [D5, F5, A5, D6], 0.03, 0.8)], 0.66),
    "device-removed": (0.32, [(chirp, 0.0, [D6, A5, F5, D5], 0.03, 0.8), (clack, 0.15, 1.0, 1500.0, 0.8)], 0.66),
    "media-insert-request": (0.4, _blips([G5, G5], 0.16, 0.08, 1.0, 0.0, 0.25), 0.6),
    "power-plug": (0.4, [(clack, 0.0, 1.0, 1400.0, 1.0), (glide, 0.05, 220, 880, 0.22, 0.7)], 0.66),
    "power-unplug": (0.4, [(glide, 0.0, 880, 200, 0.22, 0.7), (clack, 0.24, 1.0, 1300.0, 1.0)], 0.66),
    "battery-full": (0.34, _OK, 0.6),
    "battery-low": (0.42, _blips([A4, A4], 0.17, 0.10, 1.0, 0.0, 0.2), 0.68),
    "battery-caution": (0.66, _blips([A4, A4, A4], 0.17, 0.10, 1.0, 0.0, 0.2) + [(zap, 0.46, 0.14, 0.4)], 0.72),
    # Small feedback: keys and switches.
    "audio-volume-change": (0.07, [(clack, 0.0, 1.0, 2600.0, 0.25)], 0.42),
    "button-pressed": (0.06, [(clack, 0.0, 1.0, 2200.0, 0.45)], 0.34),
    "button-pressed-modifier": (0.06, [(clack, 0.0, 1.0, 1700.0, 0.6)], 0.34),
    "trash-empty": (0.42, [(zap, 0.0, 0.26, 1.0, 70.0), (glide, 0.0, 600, 90, 0.26, 0.5), (clack, 0.27, 1.0, 1200.0, 1.0)], 0.62),
    "screen-capture": (0.16, [(clack, 0.0, 1.0, 2400.0, 0.3), (clack, 0.07, 0.8, 1700.0, 0.6)], 0.5),
    # Outcomes.
    "complete": (0.34, _OK, 0.62),
    "complete-media-burn": (0.34, _OK, 0.62),
    "completion-success": (0.34, _OK, 0.62),
    "completion-partial": (0.34, [(clack, 0.0, 0.6)] + _blips([D5, A5, G5], 0.07, 0.05, 1.0, 0.03), 0.6),
    "completion-rotation": (0.2, [(clack, 0.0, 0.7, 2000.0, 0.4), (chirp, 0.04, [G5, A5, D6], 0.026, 0.6)], 0.5),
    "completion-fail": (0.4, _FAIL, 0.68),
    "complete-media-error": (0.4, _FAIL, 0.68),
    "outcome-success": (0.34, _OK, 0.62),
    "outcome-failure": (0.4, _FAIL, 0.68),
    "game-over-winner": (0.7, [(chirp, 0.0, [D5, F5, A5, D6, F6, A6], 0.03, 0.8)] + _blips([D6, A6], 0.10, 0.07, 1.0, 0.22)
                         + [(blip, 0.44, A6, 0.18)], 0.7),
    "game-over-loser": (0.8, _blips([A5, F5, D5], 0.10, 0.07) + [(glide, 0.32, 440, 110, 0.3, 0.8), (zap, 0.60, 0.16, 0.6)], 0.7),
    # The ones that keep asking.
    "phone-incoming-call": (2.0, _ring([A5, D6, A5, D6], 1.0, 2), 0.68),
    "alarm-clock-elapsed": (2.1, _ring([D6, D6, D6], 0.7, 3, 0.11), 0.7),
}


def theme():
    """The sound theme as {relative path: data}."""
    files = {"index.theme": "\n".join([
        "[Sound Theme]", "Name=Photon", "Comment=Nightgrid: relays, key switches and terminal beeps, synthesised for Photon",
        "Inherits=ocean,freedesktop", "Directories=stereo", "Example=theme-demo", "",
        "[stereo]", "OutputProfile=stereo", ""])}
    for name, (length, events, peak) in SOUNDS.items():
        files[f"stereo/{name}.wav"] = render(length, events, peak)
    return files


if __name__ == "__main__":
    import pathlib
    import sys
    out = pathlib.Path(sys.argv[1])
    for rel, data in theme().items():
        path = out / rel
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(data if isinstance(data, bytes) else data.encode())
