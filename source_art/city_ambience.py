# Synthesises the Sci-Fi battle ambience (Python 3, standard library only):
#   sounds/city_bed.wav - a 32 s seamless stereo loop of a neon city at night:
#   low city rumble, distant traffic hiss, the hum of the power grid, sputtering
#   neon signs, two maglev trains crossing the stereo field and a few hover cars.
# Run from the project root: python source_art/city_ambience.py
import math, random, struct, wave

RATE = 32000
SECONDS = 32
N = RATE * SECONDS
rng = random.Random(42)

def coef(fc):
    return 1.0 - math.exp(-2 * math.pi * fc / RATE)

def circular_lowpass(x, fc):
    # Two passes: the second starts from the state the first one ended in,
    # so the filtered loop joins its own start without a click.
    a = coef(fc)
    y = 0.0
    for i in range(len(x)):
        y += a * (x[i] - y)
    out = [0.0] * len(x)
    for i in range(len(x)):
        y += a * (x[i] - y)
        out[i] = y
    return out

def swell(i, cycles, phase, depth):
    # Whole cycles per loop keep every modulation seamless.
    return 1.0 - depth + depth * 0.5 * (1 + math.sin(2 * math.pi * cycles * i / N + phase))

def noise():
    return [rng.uniform(-1, 1) for _ in range(N)]

left = [0.0] * N
right = [0.0] * N

def add(i, s, pan):
    # pan -1 left .. 1 right, constant power.
    a = (pan + 1) * math.pi / 4
    j = i % N
    left[j] += s * math.cos(a)
    right[j] += s * math.sin(a)

# City rumble: deep filtered noise, partly shared between the ears.
shared = circular_lowpass(circular_lowpass(noise(), 90), 90)
own_l = circular_lowpass(circular_lowpass(noise(), 110), 110)
own_r = circular_lowpass(circular_lowpass(noise(), 110), 110)
for i in range(N):
    g = 3.5 * swell(i, 2, 0.0, 0.35)
    left[i] += g * (0.6 * shared[i] + 0.4 * own_l[i])
    right[i] += g * (0.6 * shared[i] + 0.4 * own_r[i])

# Distant traffic: a soft band of hiss that rises and falls like far streets.
for side, phase in ((left, 0.0), (right, 2.1)):
    raw = noise()
    hi = circular_lowpass(raw, 1600)
    lo = circular_lowpass(raw, 350)
    for i in range(N):
        side[i] += 0.55 * (hi[i] - lo[i]) * swell(i, 3, phase, 0.6)

# Power grid: 50 Hz with odd harmonics, a transformer buzz that breathes slowly.
for i in range(N):
    t = i / RATE
    s = (0.030 * math.sin(2 * math.pi * 50 * t) + 0.022 * math.sin(2 * math.pi * 100 * t)
         + 0.014 * math.sin(2 * math.pi * 150 * t) + 0.007 * math.sin(2 * math.pi * 250 * t))
    s *= swell(i, 4, 1.0, 0.3)
    left[i] += s
    right[i] += s * 0.9

# Neon signs: short sputters of a 100 Hz buzz with crackle, here and there.
for at in (1.7, 6.2, 9.9, 15.4, 22.8, 27.1, 30.3):
    start = int(at * RATE)
    pan = rng.uniform(-0.8, 0.8)
    length = int(rng.uniform(0.25, 0.6) * RATE)
    for n in range(length):
        t = n / RATE
        flick = 1.0 if math.sin(2 * math.pi * 23 * t + at) > -0.2 else 0.25
        env = min(1.0, t / 0.01) * min(1.0, (length - n) / (0.05 * RATE)) * flick
        buzz = math.copysign(1.0, math.sin(2 * math.pi * 100 * t)) * 0.5 + math.sin(2 * math.pi * 200 * t) * 0.5
        crackle = rng.uniform(-1, 1) if rng.random() < 0.02 else 0.0
        add(start + n, 0.018 * env * buzz + 0.06 * env * crackle, pan)

def pass_by(at, length, direction, pitch, loud, width):
    # One vehicle crossing the field: an air whoosh whose brightness follows the
    # distance, a motor whine with a Doppler drop, and a pan across the ears.
    centre = at + length / 2
    start = int(at * RATE)
    count = int(length * RATE)
    lp1 = lp2 = 0.0
    phase = 0.0
    for n in range(count):
        t = at + n / RATE
        d = (t - centre) / width
        near = 1.0 / (1.0 + d * d)
        edge = min(1.0, n / (0.4 * RATE), (count - n) / (0.4 * RATE))
        fc = 300 + 2600 * near
        x = rng.uniform(-1, 1)
        lp1 += coef(fc) * (x - lp1)
        lp2 += coef(fc * 0.3) * (lp1 - lp2)
        whoosh = (lp1 - lp2) * 2.2
        f = pitch * (1 + 0.07 * math.tanh(-d * 1.6))
        phase += 2 * math.pi * f / RATE
        whine = math.sin(phase) + 0.35 * math.sin(2 * phase) + 0.12 * math.sin(3.01 * phase)
        s = loud * edge * near * (whoosh + 0.11 * whine * near)
        add(start + n, s, direction * math.tanh(d * 1.3) * 0.9)

# Two maglevs: a long one left to right, a shorter one back at another pitch.
pass_by(3.0, 7.0, 1, 410, 0.5, 1.1)
pass_by(18.5, 6.0, -1, 350, 0.42, 0.9)
# Hover cars: quick, quieter, higher.
pass_by(11.0, 2.6, -1, 690, 0.22, 0.45)
pass_by(14.2, 2.2, 1, 760, 0.18, 0.4)
pass_by(27.6, 2.8, 1, 640, 0.2, 0.5)

def audible_rms(x):
    # Loudness above 200 Hz: what small speakers actually play.
    a = coef(200)
    y = 0.0
    total = 0.0
    for s in x:
        y += a * (s - y)
        total += (s - y) ** 2
    return math.sqrt(total / len(x))

def write(path, target_rms, max_peak):
    rms = (audible_rms(left) + audible_rms(right)) / 2
    peak = max(abs(s) for s in left + right)
    k = target_rms / rms
    def limit(x):
        # Soft knee above 0.6, so a loud pass never clips.
        x *= k
        m = abs(x)
        if m <= 0.6:
            return x
        return math.copysign(0.6 + (max_peak - 0.6) * math.tanh((m - 0.6) / (max_peak - 0.6)), x)
    with wave.open(path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(RATE)
        frames = bytearray()
        for a, b in zip(left, right):
            frames += struct.pack("<hh", int(round(limit(a) * 32767)), int(round(limit(b) * 32767)))
        w.writeframes(bytes(frames))
    print("audible rms %.3f, peak before the limiter %.3f" % (rms * k, peak * k))

if __name__ == "__main__":
    # About as loud as the forest bed above 200 Hz (0.13), so one gain fits both.
    write("sounds/city_bed.wav", 0.12, 0.85)
