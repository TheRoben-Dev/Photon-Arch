#!/usr/bin/env python3
"""Photon's sound theme, synthesised here: no samples, nothing recorded.

Nightgrid is a terminal, so the desktop sounds like a machine being worked.
Roben, 2026-12-01: "terminal-ish cyberpunk inspiration. very tactile
computer sounds", and on the second set: "too upbeat. they need to be a bit
more gritty and tactile". So this set is mostly mechanism, not melody:

  thunk   a relay or a contactor: a dull snap on a low body
  tick    a switch or a key: a dry click
  seek    a drive head stepping: irregular clicks in a run
  servo   a small motor running up or down
  tone    one low, dull square-wave note, slightly sour, never a tune
  buzz    a low narrow pulse: refusal
  static  crushed noise, for what went wrong

Nothing rises in a cheerful way: arrival is something seating and a drive
waking, success is a contact closing and one flat note, failure is a buzz
and static. The whole mix is darkened (low-pass near 4.5 kHz), driven a
little into saturation and reduced to 6 bits at 12 kHz, which is the grit.

Written as 16 bit mono WAV, which the sound theme specification allows next
to Ogg, so the package builds with Python alone.
"""
import math
import random
import struct

RATE = 48000


def _square(phase, freq, duty=0.5, ceiling=2600.0):
    """A square wave from its first harmonics: dull by construction."""
    s, k = 0.0, 1
    top = max(1, min(40, int(ceiling / freq)))
    while k <= top:
        s += math.sin(math.pi * k * duty) * math.cos(k * phase) / k
        k += 1
    return s * 4 / math.pi


def tone(buf, at, freq, dur=0.07, gain=1.0, duty=0.5):
    """One low terminal note: two squares a little apart (they beat), sagging
    slightly in pitch, gated hard."""
    start, n = int(at * RATE), int(dur * RATE)
    rel = int(0.010 * RATE)
    p1 = p2 = 0.0
    for i in range(n + rel):
        x = min(1.0, i / n)
        f = freq * (1 - 0.025 * x)
        p1 += 2 * math.pi * f / RATE
        p2 += 2 * math.pi * f * 1.011 / RATE
        env = min(1.0, i / 96) * (1.0 if i < n else math.exp(-(i - n) / (rel / 4)))
        buf[start + i] += gain * 0.34 * env * (1 - 0.3 * x) * (_square(p1, f, duty) + 0.6 * _square(p2, f, duty))


def buzz(buf, at, freq, dur=0.11, gain=1.0):
    """A low narrow pulse with all its edge left on."""
    start, n = int(at * RATE), int(dur * RATE)
    w = 2 * math.pi * freq / RATE
    for i in range(n):
        env = min(1.0, i / 48) * min(1.0, (n - i) / 240)
        buf[start + i] += gain * 0.5 * env * _square(w * i, freq, 0.14, 3400.0)


def tick(buf, at, gain=1.0, body=900.0):
    """A switch: a millisecond of noise and a small damped knock."""
    rng = random.Random(int(at * 4800) + int(body))
    start, n = int(at * RATE), int(0.022 * RATE)
    w = 2 * math.pi * body / RATE
    low = 0.0
    for i in range(n):
        t = i / RATE
        low += 0.5 * (rng.uniform(-1, 1) - low)
        buf[start + i] += gain * 0.8 * (1.1 * low * math.exp(-t * 1900) + 0.6 * math.sin(w * i) * math.exp(-t * 520))


def thunk(buf, at, gain=1.0, body=110.0, snap=0.7):
    """A relay pulling in: a dull snap, a low body that drops in pitch as it
    lands, and a short rattle of the frame."""
    rng = random.Random(int(at * 4800) + int(body) + 7)
    start, n = int(at * RATE), int(0.11 * RATE)
    low = phase = 0.0
    wr = 2 * math.pi * 430.0 / RATE
    for i in range(n):
        t = i / RATE
        low += 0.3 * (rng.uniform(-1, 1) - low)
        f = body * (1 + 0.9 * math.exp(-t * 180))
        phase += 2 * math.pi * f / RATE
        s = (snap * 1.6 * low * math.exp(-t * 900)
             + 1.0 * math.sin(phase) * math.exp(-t * 55)
             + 0.25 * math.sin(wr * i) * math.exp(-t * 300))
        buf[start + i] += gain * 0.8 * min(1.0, i / 24) * s


def seek(buf, at, steps, gain=1.0, pace=0.021, base=380.0):
    """A drive head stepping: clicks at an uneven pace, each on a slightly
    different note of the same small body."""
    rng = random.Random(int(at * 1000) * 31 + steps)
    t = at
    for _ in range(steps):
        tick(buf, t, gain * rng.uniform(0.55, 1.0), base * rng.choice((1.0, 1.0, 1.26, 1.5, 0.84)))
        t += pace * rng.choice((1.0, 1.0, 1.0, 2.0, 0.7))
    return t


def servo(buf, at, f0, f1, dur, gain=1.0):
    """A small motor running up or down: a narrow pulse train with an
    uneven load on it, and bearing noise underneath."""
    rng = random.Random(int(at * 1000) + int(f0) + int(f1))
    start, n = int(at * RATE), int(dur * RATE)
    phase = wob = bed = 0.0
    for i in range(n):
        x = i / n
        f = f0 * (f1 / f0) ** x
        phase += 2 * math.pi * f / RATE
        r = rng.uniform(-1, 1)
        wob += 0.004 * (r - wob)
        bed += 0.25 * (r - bed)
        env = min(1.0, i / 480) * min(1.0, (n - i) / 720)
        buf[start + i] += gain * env * (0.30 * (1 + 6 * wob) * _square(phase, f, 0.18, 3000.0) + 0.16 * bed)


def static(buf, at, dur=0.12, gain=1.0, chop=70.0):
    """Noise chopped by a low square, falling away."""
    rng = random.Random(int(at * 1000) + int(dur * 1000))
    start, n = int(at * RATE), int(dur * RATE)
    low = 0.0
    for i in range(n):
        x = i / n
        low += 0.4 * (rng.uniform(-1, 1) - low)
        gate = 1.0 if math.sin(2 * math.pi * chop * i / RATE) > -0.2 else 0.12
        buf[start + i] += gain * 0.9 * gate * (1 - x) ** 1.3 * min(1.0, i / 48) * low


def render(length, events, peak=0.7, bits=6, hold=4, drive=1.7):
    """Events onto a buffer; darkened, saturated, crushed; as WAV."""
    n = int(length * RATE)
    buf = [0.0] * (n + RATE)            # room for tails; cut below
    for fn, *args in events:
        fn(buf, *args)
    buf = buf[:n]
    top = max(1e-9, max(abs(s) for s in buf))
    a = 1 - math.exp(-2 * math.pi * 4500 / RATE)
    steps = 2 ** (bits - 1)
    l1 = l2 = held = 0.0
    for i in range(n):
        l1 += a * (buf[i] / top - l1)   # two poles: 12 dB an octave above 4.5 kHz
        l2 += a * (l1 - l2)
        s = math.tanh(drive * l2)
        if i % hold == 0:
            held = round(s * steps) / steps
        buf[i] = 0.35 * s + 0.65 * held
    fade = int(0.006 * RATE)
    for i in range(fade):
        buf[n - 1 - i] *= i / fade
    top = max(1e-9, max(abs(s) for s in buf))
    k = peak / top
    data = b"".join(struct.pack("<h", int(max(-1.0, min(1.0, s * k)) * 32767)) for s in buf)
    return (b"RIFF" + struct.pack("<I", 36 + len(data)) + b"WAVEfmt "
            + struct.pack("<IHHIIHH", 16, 1, 1, RATE, RATE * 2, 2, 16) + b"data" + struct.pack("<I", len(data)) + data)


def _tones(seq, step, dur=0.06, gain=1.0, at=0.0, duty=0.5):
    return [(tone, at + i * step, f, dur, gain, duty) for i, f in enumerate(seq)]


def _ring(pattern, period, repeats, step=0.10):
    out = []
    for r in range(repeats):
        out += [(thunk, r * period, 0.6, 150.0, 0.5)] + _tones(pattern, step, 0.07, 1.0, r * period + 0.05, 0.3)
    return out


_FAIL = [(buzz, 0.0, 82.0, 0.10), (buzz, 0.14, 65.0, 0.17), (static, 0.14, 0.17, 0.5)]
_OK = [(tick, 0.0, 0.8, 1100.0), (thunk, 0.05, 0.9, 130.0), (tone, 0.10, 294.0, 0.09)]
_WARN = [(thunk, 0.0, 0.6, 120.0, 0.4), (buzz, 0.02, 98.0, 0.09), (buzz, 0.17, 98.0, 0.09)]

# name -> (length in seconds, events, peak). Names are those of the
# freedesktop sound naming specification and the ones Plasma's own theme has.
SOUNDS = {
    # Session: the machine comes up, the machine goes down.
    "desktop-login": (1.6, [(thunk, 0.0, 1.0, 90.0, 1.0), (servo, 0.07, 38, 150, 0.60, 1.0),
                            (seek, 0.62, 11, 0.9), (thunk, 0.98, 0.7, 140.0, 0.5),
                            (tone, 1.08, 220.0, 0.20, 1.0), (tick, 1.36, 0.6, 1200.0)], 0.75),
    "desktop-logout": (1.3, [(tick, 0.0, 0.7, 1200.0), (tone, 0.03, 220.0, 0.12), (seek, 0.20, 5, 0.8),
                             (servo, 0.36, 150, 32, 0.55, 1.0), (thunk, 0.95, 1.0, 85.0, 1.0)], 0.75),
    "service-login": (0.3, [(tick, 0.0, 0.8), (seek, 0.04, 3, 0.7), (tone, 0.13, 294.0, 0.06)], 0.6),
    "service-logout": (0.3, [(tone, 0.0, 247.0, 0.06), (seek, 0.09, 3, 0.7), (thunk, 0.17, 0.7, 120.0)], 0.6),
    "theme-demo": (0.75, [(thunk, 0.0, 0.9, 110.0), (seek, 0.08, 8, 0.8), (servo, 0.08, 60, 140, 0.25, 0.5),
                          (tone, 0.42, 247.0, 0.12), (tick, 0.60, 0.7, 1200.0)], 0.7),
    # The bell and dialogs.
    "bell": (0.16, [(tick, 0.0, 0.7, 1100.0), (tone, 0.01, 330.0, 0.08, 1.0, 0.3)], 0.6),
    "bell-window-system": (0.16, [(tick, 0.0, 0.7, 1100.0), (tone, 0.01, 330.0, 0.08, 1.0, 0.3)], 0.6),
    "dialog-information": (0.26, [(tick, 0.0, 0.9, 1000.0), (tone, 0.04, 294.0, 0.08)], 0.62),
    "dialog-question": (0.34, [(tick, 0.0, 0.9, 1000.0), (tone, 0.04, 294.0, 0.06), (tick, 0.15, 0.7, 1300.0),
                               (tick, 0.20, 0.5, 1300.0)], 0.62),
    "dialog-warning": (0.40, _WARN, 0.68),
    "dialog-warning-auth": (0.40, _WARN, 0.68),
    "dialog-error": (0.42, [(thunk, 0.0, 0.9, 80.0, 0.9)] + _FAIL, 0.72),
    "dialog-error-serious": (0.58, [(thunk, 0.0, 0.9, 80.0, 0.9)] + _FAIL + [(buzz, 0.36, 65.0, 0.16)], 0.74),
    "dialog-error-critical": (0.80, [(thunk, 0.0, 1.0, 75.0, 1.0)] + _FAIL
                              + [(buzz, 0.36, 65.0, 0.12), (buzz, 0.53, 55.0, 0.20), (static, 0.53, 0.24, 0.8, 45.0)], 0.78),
    # Messages and notifications: data arriving.
    "message-new-instant": (0.26, [(seek, 0.0, 3, 0.9, 0.024, 520.0), (tone, 0.09, 330.0, 0.07, 1.0, 0.3)], 0.6),
    "message-highlight": (0.36, [(seek, 0.0, 3, 0.9, 0.024, 520.0)] + _tones([330.0, 330.0], 0.11, 0.06, 1.0, 0.09, 0.3), 0.62),
    "message-attention": (0.46, _tones([247.0, 247.0, 247.0], 0.13, 0.08, 1.0, 0.0, 0.25) + [(tick, 0.0, 0.7)], 0.65),
    "message-sent-instant": (0.14, [(tick, 0.0, 0.9, 900.0), (tick, 0.045, 0.7, 1400.0), (thunk, 0.05, 0.4, 170.0, 0.2)], 0.45),
    "message-contact-in": (0.26, [(seek, 0.0, 4, 0.8), (tone, 0.11, 294.0, 0.06)], 0.55),
    "message-contact-out": (0.26, [(tone, 0.0, 220.0, 0.06), (seek, 0.09, 4, 0.8)], 0.55),
    # Hardware: something seats, something lets go.
    "device-added": (0.36, [(thunk, 0.0, 1.0, 140.0, 0.9), (seek, 0.10, 5, 0.8), (tone, 0.24, 294.0, 0.06)], 0.66),
    "device-removed": (0.36, [(tone, 0.0, 220.0, 0.06), (seek, 0.08, 3, 0.8), (thunk, 0.18, 1.0, 95.0, 0.9)], 0.66),
    "media-insert-request": (0.42, _tones([196.0, 196.0], 0.17, 0.09, 1.0, 0.0, 0.25) + [(tick, 0.0, 0.6)], 0.6),
    "power-plug": (0.42, [(thunk, 0.0, 1.0, 85.0, 1.0), (servo, 0.06, 55, 135, 0.26, 0.9)], 0.66),
    "power-unplug": (0.42, [(servo, 0.0, 135, 48, 0.24, 0.9), (thunk, 0.25, 1.0, 80.0, 1.0)], 0.66),
    "battery-full": (0.30, _OK, 0.6),
    "battery-low": (0.40, [(buzz, 0.0, 110.0, 0.10), (buzz, 0.17, 110.0, 0.10)], 0.68),
    "battery-caution": (0.66, [(buzz, 0.0, 110.0, 0.10), (buzz, 0.17, 110.0, 0.10), (buzz, 0.34, 92.0, 0.12),
                               (static, 0.46, 0.14, 0.4)], 0.72),
    # Small feedback: keys and switches.
    "audio-volume-change": (0.06, [(tick, 0.0, 1.0, 1150.0)], 0.42),
    "button-pressed": (0.08, [(tick, 0.0, 1.0, 800.0), (thunk, 0.0, 0.3, 190.0, 0.2)], 0.36),
    "button-pressed-modifier": (0.08, [(tick, 0.0, 1.0, 620.0), (thunk, 0.0, 0.4, 150.0, 0.2)], 0.36),
    "trash-empty": (0.44, [(static, 0.0, 0.24, 1.0, 45.0), (servo, 0.0, 190, 48, 0.26, 0.7), (thunk, 0.28, 1.0, 85.0, 1.0)], 0.62),
    "screen-capture": (0.17, [(tick, 0.0, 1.0, 1400.0), (thunk, 0.05, 0.8, 170.0, 0.8)], 0.5),
    # Outcomes.
    "complete": (0.30, _OK, 0.62),
    "complete-media-burn": (0.30, _OK, 0.62),
    "completion-success": (0.30, _OK, 0.62),
    "completion-partial": (0.30, [(tick, 0.0, 0.8, 1100.0), (thunk, 0.05, 0.7, 130.0), (tone, 0.10, 247.0, 0.05, 0.7)], 0.6),
    "completion-rotation": (0.2, [(servo, 0.0, 80, 150, 0.11, 0.9), (tick, 0.12, 0.9, 1000.0)], 0.5),
    "completion-fail": (0.4, _FAIL, 0.68),
    "complete-media-error": (0.4, _FAIL, 0.68),
    "outcome-success": (0.30, _OK, 0.62),
    "outcome-failure": (0.4, _FAIL, 0.68),
    "game-over-winner": (0.7, [(thunk, 0.0, 0.9, 120.0), (seek, 0.06, 7, 0.8), (tone, 0.26, 220.0, 0.08),
                               (tone, 0.38, 294.0, 0.20)], 0.7),
    "game-over-loser": (0.8, _tones([220.0, 196.0], 0.12, 0.08) + [(servo, 0.28, 160, 36, 0.32, 1.0), (static, 0.58, 0.18, 0.6, 45.0)], 0.7),
    # The ones that keep asking.
    "phone-incoming-call": (2.0, _ring([330.0, 294.0, 330.0, 294.0], 1.0, 2), 0.68),
    "alarm-clock-elapsed": (2.1, _ring([392.0, 392.0, 392.0], 0.7, 3, 0.12), 0.7),
}


def theme():
    """The sound theme as {relative path: data}."""
    files = {"index.theme": "\n".join([
        "[Sound Theme]", "Name=Photon", "Comment=Nightgrid: relays, switches, drives and low terminal tones, synthesised for Photon",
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
