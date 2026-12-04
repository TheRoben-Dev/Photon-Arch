#!/usr/bin/env python3
"""Photon's sound theme, synthesised here: no samples, nothing recorded.

Nightgrid is a terminal, so the desktop sounds like a machine being worked.
Roben, 2026-12-01, over four rounds: "terminal-ish cyberpunk inspiration.
very tactile computer sounds"; then "too upbeat ... more gritty and
tactile"; then "less chiptune, but keep the mood. make it digital without
being chiptune or futuristic". So: mechanism first, no melody, no square
waves, no bit crushing, no sweeps.

  thunk   a relay or a contactor: a dull snap on a low body
  tick    a switch or a key: a dry click
  seek    a drive head stepping: irregular clicks in a run
  tok     the one pitched voice: a short, muted sine knock (a little FM at
          the onset, gone in a tenth of a second), like equipment
          acknowledging a key
  thud    a low overdriven knock: refusal
  hiss    band-limited noise fading in or out: a drive or a fan, at one pitch
  grains  a scatter of two-millisecond noise grains: data, or crackle

Arrival is something seating and a drive waking, success is a contact
closing and one tok, failure is two thuds and crackle. The mix is low-passed
near 5.5 kHz and driven slightly into saturation; that keeps it dark and dry.

Written as 16 bit mono WAV, which the sound theme specification allows next
to Ogg, so the package builds with Python alone.
"""
import math
import random
import struct

RATE = 48000


def tok(buf, at, freq=420.0, gain=1.0, decay=42.0):
    """A muted knock with a pitch: a sine whose onset is roughened by a
    second sine an octave up modulating it, dying away at once."""
    start, n = int(at * RATE), int(min(2.5, 6.0 / decay) * RATE)
    w = 2 * math.pi * freq / RATE
    for i in range(n):
        t = i / RATE
        mod = 1.6 * math.exp(-t * 140) * math.sin(2 * w * i)
        env = min(1.0, i / 40) * math.exp(-t * decay)
        buf[start + i] += gain * 0.75 * env * (math.sin(w * i + mod) + 0.18 * math.sin(2.76 * w * i) * math.exp(-t * 90))


def thud(buf, at, freq=62.0, dur=0.12, gain=1.0):
    """A low knock pushed into saturation, with a rasp of noise on it."""
    rng = random.Random(int(at * 1000) + int(freq))
    start, n = int(at * RATE), int(dur * RATE)
    w = 2 * math.pi * freq / RATE
    low = 0.0
    for i in range(n):
        x = i / n
        low += 0.2 * (rng.uniform(-1, 1) - low)
        env = min(1.0, i / 60) * (1 - x) ** 1.5
        buf[start + i] += gain * 0.8 * env * (math.tanh(3.2 * math.sin(w * i)) + 0.9 * low)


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


def hiss(buf, at, dur, gain=1.0, shape="in"):
    """Band-limited noise at one pitch, fading in, out, or both: a drive or
    a fan. No sweep."""
    rng = random.Random(int(at * 1000) + int(dur * 1000) + len(shape))
    start, n = int(at * RATE), int(dur * RATE)
    a = b = 0.0
    hum = 2 * math.pi * 118.0 / RATE
    for i in range(n):
        x = i / n
        r = rng.uniform(-1, 1)
        a += 0.22 * (r - a)             # below about 1.9 kHz
        b += 0.035 * (r - b)            # below about 270 Hz
        env = {"in": x ** 1.6, "out": (1 - x) ** 1.6, "both": math.sin(math.pi * x)}[shape]
        env *= min(1.0, i / 240) * min(1.0, (n - i) / 240)
        buf[start + i] += gain * env * (0.75 * (a - b) + 0.10 * math.sin(hum * i))


def grains(buf, at, dur, count, gain=1.0, fall=True):
    """Short noise grains scattered over `dur`: data moving, or crackle."""
    rng = random.Random(int(at * 1000) * 13 + count)
    for _ in range(count):
        x = rng.random() ** (1.7 if fall else 1.0)      # denser at the start when falling
        start = int((at + x * dur) * RATE)
        n = int(rng.uniform(0.0012, 0.004) * RATE)
        g = gain * rng.uniform(0.4, 1.0) * ((1 - x) if fall else 1.0)
        low = 0.0
        k = rng.uniform(0.25, 0.7)
        for i in range(n):
            low += k * (rng.uniform(-1, 1) - low)
            buf[start + i] += g * 1.2 * low * math.sin(math.pi * i / n)


def pad(buf, at, dur, freq=110.0, gain=1.0):
    """A low held fifth, swelling and going: the room the machine is in.
    Three sines a hair apart, so it moves slowly instead of standing still."""
    start, n = int(at * RATE), int(dur * RATE)
    ws = [2 * math.pi * f / RATE for f in (freq, freq * 1.5, freq * 2.003)]
    for i in range(n):
        x = i / n
        env = math.sin(math.pi * min(1.0, x / 0.35) / 2) * (1 - x) ** 1.4
        buf[start + i] += gain * 0.4 * env * (math.sin(ws[0] * i) + 0.5 * math.sin(ws[1] * i) + 0.22 * math.sin(ws[2] * i))


def render(length, events, peak=0.7, drive=1.35):
    """Events onto a buffer; darkened and lightly saturated; as WAV."""
    n = int(length * RATE)
    buf = [0.0] * (n + RATE)            # room for tails; cut below
    for fn, *args in events:
        fn(buf, *args)
    buf = buf[:n]
    top = max(1e-9, max(abs(s) for s in buf))
    a = 1 - math.exp(-2 * math.pi * 5500 / RATE)
    l1 = l2 = 0.0
    for i in range(n):
        l1 += a * (buf[i] / top - l1)   # two poles: 12 dB an octave above 5.5 kHz
        l2 += a * (l1 - l2)
        buf[i] = math.tanh(drive * l2)
    fade = int(0.006 * RATE)
    for i in range(fade):
        buf[n - 1 - i] *= i / fade
    top = max(1e-9, max(abs(s) for s in buf))
    k = peak / top
    data = b"".join(struct.pack("<h", int(max(-1.0, min(1.0, s * k)) * 32767)) for s in buf)
    return (b"RIFF" + struct.pack("<I", 36 + len(data)) + b"WAVEfmt "
            + struct.pack("<IHHIIHH", 16, 1, 1, RATE, RATE * 2, 2, 16) + b"data" + struct.pack("<I", len(data)) + data)


def _toks(seq, step, gain=1.0, at=0.0, decay=42.0):
    return [(tok, at + i * step, f, gain, decay) for i, f in enumerate(seq)]


def _ring(pattern, period, repeats, step=0.11):
    out = []
    for r in range(repeats):
        out += [(thunk, r * period, 0.6, 150.0, 0.5)] + _toks(pattern, step, 1.0, r * period + 0.05, 30.0)
    return out


_FAIL = [(thud, 0.0, 70.0, 0.11), (thud, 0.14, 55.0, 0.18), (grains, 0.14, 0.20, 14, 0.5)]
_OK = [(tick, 0.0, 0.8, 1100.0), (thunk, 0.05, 0.9, 130.0), (tok, 0.10, 392.0, 1.0, 34.0)]
_WARN = [(tick, 0.0, 0.8, 900.0), (tok, 0.01, 196.0, 1.0, 30.0), (tok, 0.17, 196.0, 1.0, 30.0)]

# name -> (length in seconds, events, peak). Names are those of the
# freedesktop sound naming specification and the ones Plasma's own theme has.
SOUNDS = {
    # Session: the machine comes up, the machine goes down.
    # Photon's signature (Roben: "a little longer ... and very symbolic of
    # its identity"): power lands, the drive wakes and seeks, then the motif:
    # knock, knock-knock, and one long low knock over a held fifth. The motif
    # steps down (E, E, B, A), so it settles instead of cheering. Logout is
    # the same motif going out, shorter.
    "desktop-login": (4.3, [(thunk, 0.0, 1.0, 90.0, 1.0), (hiss, 0.06, 1.45, 1.1, "in"),
                            (seek, 0.62, 7, 0.8), (grains, 0.62, 0.7, 14, 0.3, False), (seek, 1.02, 9, 0.9),
                            (thunk, 1.42, 0.9, 130.0, 0.6),
                            (tok, 1.72, 330.0, 0.9, 22.0), (tick, 1.72, 0.5, 1100.0),
                            (tok, 2.12, 330.0, 0.9, 26.0), (tok, 2.32, 247.0, 0.95, 20.0),
                            (thunk, 2.74, 0.7, 110.0, 0.4), (tok, 2.76, 220.0, 1.0, 3.6), (pad, 2.60, 1.65, 110.0, 0.55),
                            (tick, 3.98, 0.5, 1200.0)], 0.75),
    "desktop-logout": (2.2, [(tick, 0.0, 0.7, 1200.0), (tok, 0.03, 330.0, 0.9, 26.0), (tok, 0.23, 247.0, 0.95, 22.0),
                             (tok, 0.55, 220.0, 1.0, 5.0), (pad, 0.45, 1.1, 110.0, 0.45), (seek, 0.80, 5, 0.6),
                             (hiss, 0.85, 0.85, 0.5, "out"), (thunk, 1.78, 1.0, 85.0, 1.0)], 0.75),
    # Power off, sleep and wake: the login sound's four knocks (E E B A) and
    # its mechanism, each with its own shape (Roben, 2026-12-02). The times
    # are also the beats of the animations (power_scenes in grid_wallpaper.py).
    "system-shutdown": (3.1, [(tick, 0.0, 0.6, 1200.0),
                              (tok, 0.05, 330.0, 0.9, 24.0), (tok, 0.45, 330.0, 0.9, 26.0), (tok, 0.65, 247.0, 0.95, 20.0),
                              (tok, 1.09, 220.0, 1.0, 4.2), (pad, 0.95, 1.55, 110.0, 0.5),
                              (seek, 1.50, 9, 0.8), (grains, 1.50, 0.6, 12, 0.3, True), (seek, 1.88, 7, 0.7),
                              (hiss, 1.30, 1.25, 0.9, "out"), (thunk, 2.60, 1.0, 85.0, 1.0)], 0.75),
    "suspend-start": (1.8, [(tick, 0.0, 0.6, 1200.0), (tok, 0.04, 330.0, 0.9, 24.0), (tok, 0.34, 220.0, 1.0, 5.0),
                            (pad, 0.28, 1.0, 110.0, 0.4), (seek, 0.62, 5, 0.6), (hiss, 0.55, 0.8, 0.6, "out"),
                            (thunk, 1.40, 0.8, 95.0, 0.5)], 0.7),
    "suspend-resume": (1.7, [(thunk, 0.0, 0.8, 95.0, 0.7), (hiss, 0.04, 0.58, 0.7, "in"), (seek, 0.30, 5, 0.7),
                             (thunk, 0.62, 0.7, 130.0, 0.5),
                             (tok, 0.84, 220.0, 0.95, 22.0), (tok, 1.04, 330.0, 1.0, 6.0), (tick, 1.04, 0.5, 1100.0),
                             (tick, 1.46, 0.5, 1200.0)], 0.7),
    "service-login": (0.3, [(tick, 0.0, 0.8), (seek, 0.04, 3, 0.7), (tok, 0.13, 392.0, 1.0, 40.0)], 0.6),
    "service-logout": (0.3, [(tok, 0.0, 330.0, 1.0, 40.0), (seek, 0.09, 3, 0.7), (thunk, 0.17, 0.7, 120.0)], 0.6),
    "theme-demo": (0.75, [(thunk, 0.0, 0.9, 110.0), (seek, 0.08, 8, 0.8), (grains, 0.08, 0.25, 8, 0.35, False),
                          (tok, 0.42, 330.0, 1.0, 20.0), (tick, 0.62, 0.7, 1200.0)], 0.7),
    # The bell and dialogs.
    "bell": (0.16, [(tick, 0.0, 0.7, 1100.0), (tok, 0.005, 440.0, 1.0, 38.0)], 0.6),
    "bell-window-system": (0.16, [(tick, 0.0, 0.7, 1100.0), (tok, 0.005, 440.0, 1.0, 38.0)], 0.6),
    "dialog-information": (0.26, [(tick, 0.0, 0.9, 1000.0), (tok, 0.04, 392.0, 1.0, 34.0)], 0.62),
    "dialog-question": (0.34, [(tick, 0.0, 0.9, 1000.0), (tok, 0.04, 392.0, 1.0, 40.0), (tick, 0.16, 0.7, 1300.0),
                               (tick, 0.21, 0.5, 1300.0)], 0.62),
    "dialog-warning": (0.40, _WARN, 0.68),
    "dialog-warning-auth": (0.40, _WARN, 0.68),
    "dialog-error": (0.42, [(thunk, 0.0, 0.9, 80.0, 0.9)] + _FAIL, 0.72),
    "dialog-error-serious": (0.58, [(thunk, 0.0, 0.9, 80.0, 0.9)] + _FAIL + [(thud, 0.36, 55.0, 0.17)], 0.74),
    "dialog-error-critical": (0.80, [(thunk, 0.0, 1.0, 75.0, 1.0)] + _FAIL
                              + [(thud, 0.36, 55.0, 0.13), (thud, 0.53, 48.0, 0.22), (grains, 0.53, 0.25, 22, 0.7)], 0.78),
    # Messages and notifications: data arriving.
    "message-new-instant": (0.26, [(seek, 0.0, 3, 0.9, 0.024, 520.0), (tok, 0.09, 440.0, 1.0, 36.0)], 0.6),
    "message-highlight": (0.36, [(seek, 0.0, 3, 0.9, 0.024, 520.0)] + _toks([440.0, 440.0], 0.11, 1.0, 0.09, 38.0), 0.62),
    "message-attention": (0.46, _toks([330.0, 330.0, 330.0], 0.13, 1.0, 0.0, 34.0) + [(tick, 0.0, 0.7)], 0.65),
    "message-sent-instant": (0.14, [(tick, 0.0, 0.9, 900.0), (tick, 0.045, 0.7, 1400.0), (thunk, 0.05, 0.4, 170.0, 0.2)], 0.45),
    "message-contact-in": (0.26, [(seek, 0.0, 4, 0.8), (tok, 0.11, 392.0, 1.0, 40.0)], 0.55),
    "message-contact-out": (0.26, [(tok, 0.0, 294.0, 1.0, 40.0), (seek, 0.09, 4, 0.8)], 0.55),
    # Hardware: something seats, something lets go.
    "device-added": (0.36, [(thunk, 0.0, 1.0, 140.0, 0.9), (seek, 0.10, 5, 0.8), (tok, 0.24, 392.0, 1.0, 40.0)], 0.66),
    "device-removed": (0.36, [(tok, 0.0, 294.0, 1.0, 40.0), (seek, 0.08, 3, 0.8), (thunk, 0.18, 1.0, 95.0, 0.9)], 0.66),
    "media-insert-request": (0.42, _toks([262.0, 262.0], 0.17, 1.0, 0.0, 30.0) + [(tick, 0.0, 0.6)], 0.6),
    "power-plug": (0.42, [(thunk, 0.0, 1.0, 85.0, 1.0), (hiss, 0.05, 0.26, 0.5, "in"), (tick, 0.31, 0.8, 1000.0)], 0.66),
    "power-unplug": (0.42, [(tick, 0.0, 0.8, 1000.0), (hiss, 0.01, 0.24, 0.5, "out"), (thunk, 0.25, 1.0, 80.0, 1.0)], 0.66),
    "battery-full": (0.30, _OK, 0.6),
    "battery-low": (0.40, [(tok, 0.0, 220.0, 1.0, 28.0), (tok, 0.17, 220.0, 1.0, 28.0)], 0.68),
    "battery-caution": (0.66, [(tok, 0.0, 220.0, 1.0, 28.0), (tok, 0.17, 220.0, 1.0, 28.0), (thud, 0.34, 62.0, 0.14),
                               (grains, 0.36, 0.2, 10, 0.4)], 0.72),
    # Small feedback: keys and switches.
    "audio-volume-change": (0.06, [(tick, 0.0, 1.0, 1150.0)], 0.42),
    "button-pressed": (0.08, [(tick, 0.0, 1.0, 800.0), (thunk, 0.0, 0.3, 190.0, 0.2)], 0.36),
    "button-pressed-modifier": (0.08, [(tick, 0.0, 1.0, 620.0), (thunk, 0.0, 0.4, 150.0, 0.2)], 0.36),
    "trash-empty": (0.44, [(grains, 0.0, 0.26, 34, 1.0), (hiss, 0.0, 0.26, 0.3, "out"), (thunk, 0.28, 1.0, 85.0, 1.0)], 0.62),
    "screen-capture": (0.17, [(tick, 0.0, 1.0, 1400.0), (thunk, 0.05, 0.8, 170.0, 0.8)], 0.5),
    # Outcomes.
    "complete": (0.30, _OK, 0.62),
    "complete-media-burn": (0.30, _OK, 0.62),
    "completion-success": (0.30, _OK, 0.62),
    "completion-partial": (0.30, [(tick, 0.0, 0.8, 1100.0), (thunk, 0.05, 0.7, 130.0), (tok, 0.10, 294.0, 0.7, 44.0)], 0.6),
    "completion-rotation": (0.2, [(seek, 0.0, 3, 0.8), (tick, 0.12, 0.9, 1000.0)], 0.5),
    "completion-fail": (0.4, _FAIL, 0.68),
    "complete-media-error": (0.4, _FAIL, 0.68),
    "outcome-success": (0.30, _OK, 0.62),
    "outcome-failure": (0.4, _FAIL, 0.68),
    "game-over-winner": (0.7, [(thunk, 0.0, 0.9, 120.0), (seek, 0.06, 7, 0.8), (tok, 0.26, 392.0, 1.0, 36.0),
                               (tok, 0.38, 392.0, 1.0, 14.0)], 0.7),
    "game-over-loser": (0.8, _toks([294.0, 262.0], 0.12, 1.0, 0.0, 34.0) + [(hiss, 0.26, 0.34, 0.5, "out"),
                                                                           (thud, 0.50, 55.0, 0.16), (grains, 0.50, 0.22, 12, 0.5)], 0.7),
    # The ones that keep asking.
    "phone-incoming-call": (2.0, _ring([440.0, 392.0, 440.0, 392.0], 1.0, 2), 0.68),
    "alarm-clock-elapsed": (2.1, _ring([523.0, 523.0, 523.0], 0.7, 3, 0.12), 0.7),
    # The rest of the freedesktop theme and the specification (2026-12-04: no
    # stock sound left; until then these came from the freedesktop theme).
    "message-new-email": (0.42, [(seek, 0.0, 4, 0.8, 0.024, 460.0), (tok, 0.12, 392.0, 1.0, 36.0),
                                 (tok, 0.24, 330.0, 0.7, 40.0)], 0.6),
    "message-sent-email": (0.3, [(tok, 0.0, 330.0, 0.8, 40.0), (seek, 0.08, 4, 0.8), (tick, 0.22, 0.6, 1300.0)], 0.5),
    "message": (0.26, [(seek, 0.0, 3, 0.9, 0.024, 520.0), (tok, 0.09, 440.0, 1.0, 36.0)], 0.6),
    "window-attention": (0.36, _toks([330.0, 330.0], 0.13, 1.0, 0.0, 34.0) + [(tick, 0.0, 0.7)], 0.6),
    "window-question": (0.34, [(tick, 0.0, 0.9, 1000.0), (tok, 0.04, 392.0, 1.0, 40.0), (tick, 0.16, 0.7, 1300.0),
                               (tok, 0.18, 440.0, 0.8, 40.0)], 0.6),
    "camera-shutter": (0.2, [(tick, 0.0, 1.0, 1500.0), (hiss, 0.005, 0.05, 0.4, "out"), (thunk, 0.06, 0.8, 190.0, 0.9)], 0.55),
    "network-connectivity-established": (0.42, [(seek, 0.0, 5, 0.8), (thunk, 0.13, 0.8, 140.0), (tok, 0.2, 392.0, 1.0, 38.0)], 0.6),
    "network-connectivity-lost": (0.42, [(tok, 0.0, 294.0, 1.0, 38.0), (seek, 0.09, 4, 0.7), (thud, 0.22, 62.0, 0.12, 0.8)], 0.62),
    "network-connectivity-error": (0.4, _FAIL, 0.66),
    "phone-outgoing-calling": (2.0, [(thunk, 0.0, 0.5, 150.0, 0.4), (hiss, 0.0, 1.0, 0.25, "both"),
                                     (tok, 0.02, 330.0, 0.8, 8.0)], 0.5),
    "phone-outgoing-busy": (1.0, _toks([294.0, 294.0, 294.0], 0.3, 1.0, 0.0, 16.0), 0.55),
    "phone-hangup": (0.3, [(tok, 0.0, 294.0, 0.9, 40.0), (thunk, 0.08, 1.0, 90.0, 0.9)], 0.6),
    "suspend-error": (0.6, [(thunk, 0.0, 0.9, 80.0, 0.9)] + _FAIL, 0.7),
    "count-down": (0.12, [(tick, 0.0, 1.0, 1000.0), (tok, 0.004, 523.0, 0.8, 50.0)], 0.5),
    "item-deleted": (0.3, [(grains, 0.0, 0.16, 18, 0.8), (thunk, 0.17, 0.8, 95.0, 0.8)], 0.5),
    "software-update-available": (0.45, [(seek, 0.0, 6, 0.8), (tok, 0.18, 392.0, 1.0, 36.0)], 0.6),
    "software-update-urgent": (0.5, [(seek, 0.0, 4, 0.8)] + _toks([392.0, 392.0], 0.13, 1.0, 0.12, 34.0), 0.65),
    "system-ready": (0.5, [(thunk, 0.0, 0.9, 110.0), (seek, 0.08, 6, 0.8), (tok, 0.28, 392.0, 1.0, 36.0)], 0.6),
    "desktop-screen-change": (0.36, [(thunk, 0.0, 0.9, 130.0, 0.8), (hiss, 0.03, 0.2, 0.4, "out"), (tick, 0.25, 0.7)], 0.55),
    # Speaker test (Plasma's Audio page): each channel is the same knock at
    # its own pitch, low to high left to right; the subwoofer gets a thud.
    "audio-test-signal": (1.0, [(tok, 0.0, 440.0, 1.0, 5.0)], 0.6),
    "audio-channel-front-left": (0.5, _toks([294.0, 294.0], 0.16, 1.0, 0.0, 22.0), 0.66),
    "audio-channel-front-center": (0.5, _toks([392.0, 392.0], 0.16, 1.0, 0.0, 22.0), 0.66),
    "audio-channel-front-right": (0.5, _toks([523.0, 523.0], 0.16, 1.0, 0.0, 22.0), 0.66),
    "audio-channel-side-left": (0.5, _toks([262.0, 262.0, 262.0], 0.12, 1.0, 0.0, 26.0), 0.66),
    "audio-channel-side-right": (0.5, _toks([587.0, 587.0, 587.0], 0.12, 1.0, 0.0, 26.0), 0.66),
    "audio-channel-rear-left": (0.6, _toks([220.0, 220.0, 220.0, 220.0], 0.1, 1.0, 0.0, 30.0), 0.66),
    "audio-channel-rear-center": (0.6, _toks([330.0, 330.0, 330.0, 330.0], 0.1, 1.0, 0.0, 30.0), 0.66),
    "audio-channel-rear-right": (0.6, _toks([659.0, 659.0, 659.0, 659.0], 0.1, 1.0, 0.0, 30.0), 0.66),
    "audio-channel-lfe": (0.6, [(thud, 0.0, 45.0, 0.2), (thud, 0.26, 45.0, 0.2)], 0.7),
}


# --- Dossier ------------------------------------------------------------------
# A second sound theme, "Photon Dossier" (2026-12-04, Roben: "redesign them to
# fit Dossier"). Same machine, but the machine keeps a record: a dot-matrix
# print head instead of the pitched knock, a rubber stamp for a decision,
# paper feeding. Still no melody, no squares, no sweeps. It replaces the
# alerts and inherits everything else (the login signature too) from Photon.

def printhead(buf, at, dur, gain=1.0, rate=620.0, body=1400.0):
    """A dot-matrix print head: needles striking at a steady rate, which the
    ear hears as a dry buzz with a pitch; each strike a tiny damped click."""
    rng = random.Random(int(at * 1000) * 7 + int(rate))
    w = 2 * math.pi * body / RATE
    n_hits = max(1, int(dur * rate))
    for h in range(n_hits):
        t0 = at + h / rate + rng.uniform(-0.00012, 0.00012)
        start = int(t0 * RATE)
        g = gain * rng.uniform(0.6, 1.0) * (0.55 + 0.45 * math.sin(math.pi * (h + 0.5) / n_hits))
        for i in range(int(0.0035 * RATE)):
            t = i / RATE
            buf[start + i] += g * 0.5 * math.sin(w * i) * math.exp(-t * 1500)


def stamp(buf, at, gain=1.0, body=95.0):
    """A rubber stamp landing on paper: a felt-dull knock with no pitch drop
    and a breath of paper under it."""
    rng = random.Random(int(at * 4800) + int(body) + 11)
    start, n = int(at * RATE), int(0.14 * RATE)
    w = 2 * math.pi * body / RATE
    low = 0.0
    for i in range(n):
        t = i / RATE
        low += 0.12 * (rng.uniform(-1, 1) - low)
        buf[start + i] += gain * 0.9 * min(1.0, i / 30) * (
            math.sin(w * i) * math.exp(-t * 48) + 2.2 * low * math.exp(-t * 70))


def feed(buf, at, lines, gain=1.0, pace=0.045):
    """Paper advancing: a regular ratchet of ticks over a low hiss."""
    hiss(buf, at, lines * pace + 0.04, gain * 0.35, "both")
    for i in range(lines):
        tick(buf, at + i * pace, gain * 0.8, 700.0)


_D_OK = [(printhead, 0.0, 0.05, 0.8), (stamp, 0.07, 1.0)]
_D_FAIL = [(stamp, 0.0, 1.0, 80.0), (stamp, 0.15, 1.0, 66.0), (grains, 0.15, 0.2, 12, 0.4)]
_D_WARN = [(printhead, 0.0, 0.04, 0.8, 420.0), (printhead, 0.12, 0.04, 0.8, 420.0)]

DOSSIER = {
    "theme-demo": (1.2, [(feed, 0.0, 3, 0.8), (printhead, 0.16, 0.22, 0.9), (printhead, 0.42, 0.08, 0.8, 540.0),
                         (stamp, 0.6, 1.0)], 0.62),
    "bell": (0.1, [(printhead, 0.0, 0.03, 1.0, 700.0)], 0.5),
    "bell-window-system": (0.1, [(printhead, 0.0, 0.03, 1.0, 700.0)], 0.5),
    "dialog-information": (0.2, [(tick, 0.0, 0.8, 1000.0), (printhead, 0.02, 0.06, 1.0)], 0.6),
    "dialog-question": (0.3, [(printhead, 0.0, 0.05, 1.0), (printhead, 0.12, 0.05, 1.0, 760.0)], 0.6),
    "dialog-warning": (0.3, _D_WARN, 0.66), "dialog-warning-auth": (0.3, _D_WARN, 0.66),
    "dialog-error": (0.45, _D_FAIL, 0.72), "dialog-error-serious": (0.55, _D_FAIL + [(thud, 0.36, 55.0, 0.14)], 0.74),
    "dialog-error-critical": (0.7, _D_FAIL + [(stamp, 0.32, 1.0, 58.0), (thud, 0.46, 50.0, 0.2)], 0.76),
    "message-new-instant": (0.24, [(feed, 0.0, 1, 0.7), (printhead, 0.05, 0.08, 1.0)], 0.6),
    "message": (0.24, [(feed, 0.0, 1, 0.7), (printhead, 0.05, 0.08, 1.0)], 0.6),
    "message-new-email": (0.4, [(feed, 0.0, 2, 0.7), (printhead, 0.1, 0.1, 1.0), (printhead, 0.24, 0.05, 0.8, 540.0)], 0.6),
    "message-highlight": (0.3, [(printhead, 0.0, 0.06, 1.0), (printhead, 0.12, 0.06, 1.0)], 0.62),
    "message-attention": (0.42, [(printhead, 0.0, 0.05, 1.0, 480.0), (printhead, 0.13, 0.05, 1.0, 480.0),
                                 (printhead, 0.26, 0.05, 1.0, 480.0)], 0.64),
    "window-attention": (0.3, [(printhead, 0.0, 0.05, 1.0, 480.0), (printhead, 0.13, 0.05, 1.0, 480.0)], 0.6),
    "message-sent-instant": (0.14, [(feed, 0.0, 2, 0.8)], 0.45),
    "complete": (0.3, _D_OK, 0.62), "completion-success": (0.3, _D_OK, 0.62), "outcome-success": (0.3, _D_OK, 0.62),
    "complete-media-burn": (0.3, _D_OK, 0.62), "battery-full": (0.3, _D_OK, 0.6),
    "completion-fail": (0.4, _D_FAIL, 0.68), "outcome-failure": (0.4, _D_FAIL, 0.68), "complete-media-error": (0.4, _D_FAIL, 0.68),
    "trash-empty": (0.5, [(printhead, 0.0, 0.18, 0.7, 900.0), (grains, 0.04, 0.2, 24, 0.7), (stamp, 0.3, 1.0, 80.0)], 0.6),
    "item-deleted": (0.3, [(grains, 0.0, 0.14, 16, 0.7), (stamp, 0.15, 0.8, 85.0)], 0.5),
    "screen-capture": (0.2, [(tick, 0.0, 1.0, 1500.0), (stamp, 0.05, 0.8, 140.0)], 0.5),
    "camera-shutter": (0.2, [(tick, 0.0, 1.0, 1500.0), (stamp, 0.05, 0.8, 140.0)], 0.5),
    "device-added": (0.36, [(thunk, 0.0, 1.0, 140.0, 0.9), (feed, 0.08, 2, 0.7), (printhead, 0.2, 0.06, 1.0)], 0.66),
    "device-removed": (0.36, [(printhead, 0.0, 0.06, 1.0, 480.0), (feed, 0.08, 2, 0.7), (thunk, 0.2, 1.0, 95.0, 0.9)], 0.66),
}


def dossier_theme():
    """The Dossier variant as {relative path: data}; inherits Photon."""
    files = {"index.theme": "\n".join([
        "[Sound Theme]", "Name=Photon Dossier", "Comment=Dossier: a print head, a stamp and paper feed, synthesised for Photon",
        "Inherits=Photon,ocean,freedesktop", "Directories=stereo", "Example=theme-demo", "",
        "[stereo]", "OutputProfile=stereo", ""])}
    for name, (length, events, peak) in DOSSIER.items():
        files[f"stereo/{name}.wav"] = render(length, events, peak)
    return files


def theme():
    """The sound theme as {relative path: data}."""
    files = {"index.theme": "\n".join([
        "[Sound Theme]", "Name=Photon", "Comment=Nightgrid: relays, switches, drives and muted knocks, synthesised for Photon",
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
