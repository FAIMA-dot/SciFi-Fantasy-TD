# Synthesises the exo-soldier's sounds (Python 3, standard library only):
#   sounds/exo_arrive.wav   - hydraulics hiss, servos spin up, the frame lands
#   sounds/exo_step.wav     - one heavy footfall: a thud, a short clank, a servo
#   sounds/exo_down_0-3.wav - the frame powers down and falls apart (four takes)
# The soldier's own cry plays with exo_down, so these carry only the machine.
# Run from the project root: python source_art/exo_sounds.py
import math, random, struct, wave

RATE = 48000

def write(path, samples, peak):
    top = max(abs(s) for s in samples) or 1.0
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(round(s / top * peak * 32767))) for s in samples))

def silence(seconds):
    return [0.0] * int(RATE * seconds)

def mix(out, start, samples, gain=1.0):
    at = int(RATE * start)
    for i, s in enumerate(samples):
        if at + i < len(out):
            out[at + i] += gain * s

class Band:
    # A resonant band-pass (state variable filter) for shaped noise.
    def __init__(self, freq, q):
        self.low = self.band = 0.0
        self.set(freq, q)
    def set(self, freq, q):
        self.f = 2 * math.sin(math.pi * min(freq, RATE / 6) / RATE)
        self.q = 1.0 / q
    def run(self, x):
        self.low += self.f * self.band
        high = x - self.low - self.q * self.band
        self.band += self.f * high
        return self.band

def thud(seconds, top, bottom, decay, rng):
    # A heavy body hitting the ground: a falling low sine and a dull click.
    out = []
    phase = 0.0
    lp = 0.0
    for i in range(int(RATE * seconds)):
        t = i / RATE
        freq = bottom + (top - bottom) * math.exp(-t / 0.03)
        phase += 2 * math.pi * freq / RATE
        s = math.sin(phase) * math.exp(-t / decay)
        if t < 0.006:
            lp += 0.35 * (rng.uniform(-1, 1) - lp)
            s += 0.9 * lp * (1 - t / 0.006)
        out.append(s * min(1.0, t / 0.0015))
    return out

def clank(seconds, base, decay, rng, bright=1.0):
    # Struck steel plate: inharmonic partials, each slightly detuned.
    ratios = [(1.0, 1.0), (1.56, 0.7), (2.31, 0.5), (3.07, 0.32), (4.19, 0.2 * bright)]
    phases = [rng.uniform(0, 6.28) for _ in ratios]
    out = []
    for i in range(int(RATE * seconds)):
        t = i / RATE
        s = 0.0
        for (ratio, amp), ph in zip(ratios, phases):
            s += amp * math.sin(2 * math.pi * base * ratio * t + ph) * math.exp(-t * ratio / decay)
        out.append(s * min(1.0, t / 0.0008))
    return out

def servo(seconds, start, end, level, buzz=0.35):
    # An electric motor: a gliding tone with odd harmonics and a gear buzz.
    out = []
    phase = 0.0
    n = int(RATE * seconds)
    for i in range(n):
        t = i / RATE
        x = i / n
        freq = start * (end / start) ** x
        phase += 2 * math.pi * freq / RATE
        tone = math.sin(phase) + 0.33 * math.sin(3 * phase) + 0.18 * math.sin(5 * phase)
        gear = 1.0 - buzz + buzz * (0.5 + 0.5 * math.sin(phase * 0.125))
        env = min(1.0, t / 0.02) * min(1.0, (seconds - t) / 0.04)
        out.append(level * tone * gear * env)
    return out

def hiss(seconds, freq, q, level, rng, attack=0.01, sweep=1.0):
    # Hydraulic release: band-passed noise that opens and settles.
    band = Band(freq, q)
    out = []
    n = int(RATE * seconds)
    for i in range(n):
        t = i / RATE
        band.set(freq * (sweep ** (i / n)), q)
        env = min(1.0, t / attack) * math.exp(-3.2 * t / seconds)
        out.append(level * env * band.run(rng.uniform(-1, 1)))
    return out

def arrive():
    rng = random.Random(41)
    out = silence(0.82)
    mix(out, 0.0, hiss(0.42, 3800, 1.4, 1.0, rng, attack=0.004, sweep=0.55), 0.4)
    mix(out, 0.03, servo(0.30, 170, 540, 0.36))
    mix(out, 0.31, thud(0.32, 120, 46, 0.09, rng), 0.95)
    mix(out, 0.31, clank(0.35, 640, 0.16, rng), 0.32)
    mix(out, 0.47, servo(0.12, 420, 610, 0.18))
    mix(out, 0.50, hiss(0.25, 2600, 2.0, 0.5, rng, attack=0.01, sweep=0.7), 0.35)
    return out

def step():
    rng = random.Random(42)
    out = silence(0.30)
    mix(out, 0.0, thud(0.26, 105, 52, 0.055, rng), 1.0)
    mix(out, 0.004, clank(0.16, 1020, 0.10, rng, bright=0.6), 0.26)
    mix(out, 0.02, servo(0.09, 560, 760, 0.12, buzz=0.5))
    return out

def down(take):
    rng = random.Random(430 + take)
    out = silence(1.12)
    start = [700, 660, 740, 690][take]
    # The frame loses power: the motors wind down and stutter.
    wind = servo(0.78, start, 85, 0.42, buzz=0.45)
    for i in range(len(wind)):
        t = i / RATE
        stutter = 1.0 if t < 0.35 else 0.55 + 0.45 * math.sin(2 * math.pi * (17 + 9 * t) * t) ** 2
        wind[i] *= stutter * math.exp(-1.4 * t)
    mix(out, 0.0, wind)
    # Sparks from the power pack.
    for j in range(5):
        at = 0.01 + rng.uniform(0, 0.2)
        mix(out, at, hiss(0.025, rng.uniform(3000, 6000), 3.0, 1.0, rng, attack=0.001), 0.5)
    mix(out, 0.12, hiss(0.45, 2200, 1.5, 1.0, rng, attack=0.03, sweep=0.6), 0.28)
    # The frame folds: a body thump and plates striking the ground.
    knees = [0.30, 0.28, 0.33, 0.31][take]
    mix(out, knees, thud(0.36, 95, 42, 0.11, rng), 0.95)
    for j, (gap, base, gain) in enumerate([(0.0, 760, 0.42), (0.13, 1180, 0.30), (0.24, 930, 0.2)]):
        mix(out, knees + gap + rng.uniform(-0.015, 0.015), clank(0.3, base * rng.uniform(0.94, 1.06), 0.13, rng), gain)
    return out

if __name__ == "__main__":
    write("sounds/exo_arrive.wav", arrive(), 0.84)
    write("sounds/exo_step.wav", step(), 0.73)
    for take in range(4):
        write("sounds/exo_down_%d.wav" % take, down(take), 0.73)
