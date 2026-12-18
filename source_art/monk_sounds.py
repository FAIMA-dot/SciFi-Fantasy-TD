# Synthesises the monk's sounds (Python 3, standard library only):
#   sounds/monk_bell.wav - a short hand bell when a monk leaves the portal
#   sounds/monk_hum.wav  - a quiet 4 s seamless drone while a monk's aura is on the road
# Run from the project root: python source_art/monk_sounds.py
import math, random, struct, wave

RATE = 48000

def write(path, samples, peak):
    top = max(abs(s) for s in samples) or 1.0
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(round(s / top * peak * 32767))) for s in samples))

def bell():
    # A bronze hand bell: inharmonic partials with a minor third, each a
    # close pair for a slow shimmer, plus a short muffled strike.
    f = 587.3
    partials = [(0.5, 0.30, 1.30), (1.0, 1.00, 1.10), (1.19, 0.45, 0.75), (1.5, 0.30, 0.60),
                (2.0, 0.40, 0.50), (2.74, 0.22, 0.30), (3.76, 0.12, 0.18), (5.40, 0.07, 0.09)]
    n = int(RATE * 1.6)
    rng = random.Random(7)
    out = []
    lp = 0.0
    for i in range(n):
        t = i / RATE
        s = 0.0
        for ratio, amp, decay in partials:
            env = amp * math.exp(-t / decay)
            for detune in (-0.35, 0.35):
                s += 0.5 * env * math.sin(2 * math.pi * (f * ratio + detune) * t)
        if t < 0.012:
            lp += 0.25 * (rng.uniform(-1, 1) - lp)
            s += 0.8 * lp * (1 - t / 0.012)
        s *= min(1.0, t / 0.002)
        if t > 1.45:
            s *= (1.6 - t) / 0.15
        out.append(s)
    return out

def hum():
    # Every frequency is a multiple of 0.25 Hz, so 4 s loop without a seam.
    n = RATE * 4
    voices = [(98.0, 1.0), (147.0, 0.45), (196.0, 0.35), (196.5, 0.35), (294.0, 0.10), (784.0, 0.025)]
    out = []
    for i in range(n):
        t = i / RATE
        breath = 0.8 + 0.2 * math.sin(2 * math.pi * 0.5 * t)
        out.append(breath * sum(a * math.sin(2 * math.pi * fr * t) for fr, a in voices))
    return out

if __name__ == "__main__":
    write("sounds/monk_bell.wav", bell(), 0.85)
    write("sounds/monk_hum.wav", hum(), 0.6)
