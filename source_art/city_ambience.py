# Synthesises the Sci-Fi battle ambience (Python 3, standard library only):
#   sounds/city_bed.wav - a 32 s seamless stereo loop of a neon city at night:
#   a soft low city chord, single cars on distant streets, far horns and a station
#   chime with echoes, the power grid and neon signs, two maglev trains crossing
#   the stereo field and a few hover cars. No continuous hiss: every noisy sound
#   is a single event with quiet gaps around it.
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

def place(at, samples, pan, echo=True):
    # Distant sounds bounce between buildings: quieter copies from the other side.
    taps = [(0.0, 1.0, pan), (0.13, 0.32, -pan * 0.6), (0.29, 0.18, pan * 0.4), (0.47, 0.09, -pan * 0.3)]
    for delay, gain, side in (taps if echo else taps[:1]):
        first = int((at + delay) * RATE)
        for n, v in enumerate(samples):
            add(first + n, v * gain, side)

# City glow: a soft low chord (A, E, A) instead of a noise rumble. Every
# frequency is a multiple of 1/32 Hz, so the loop has no seam; the pairs beat slowly.
for i in range(N):
    t = i / RATE
    breath = swell(i, 2, 0.0, 0.4)
    s = (0.050 * math.sin(2 * math.pi * 55.0 * t) + 0.030 * math.sin(2 * math.pi * 82.5 * t)
         + 0.022 * math.sin(2 * math.pi * 110.0 * t) + 0.022 * math.sin(2 * math.pi * 110.25 * t)
         + 0.008 * math.sin(2 * math.pi * 165.0 * t + 1.0))
    left[i] += s * breath
    right[i] += s * swell(i, 2, 1.3, 0.4)

# A very low rumble of the street, far below the hiss range.
rumble = circular_lowpass(circular_lowpass(noise(), 70), 70)
for i in range(N):
    left[i] += 1.6 * rumble[i]
    right[i] += 1.6 * rumble[(i + RATE // 3) % N]

# Power grid: a quiet 50 Hz transformer hum that breathes slowly.
for i in range(N):
    t = i / RATE
    s = (0.020 * math.sin(2 * math.pi * 50 * t) + 0.014 * math.sin(2 * math.pi * 100 * t)
         + 0.006 * math.sin(2 * math.pi * 150 * t))
    s *= swell(i, 4, 1.0, 0.3)
    left[i] += s
    right[i] += s * 0.9

def car(length, engine):
    # A car on a distant street: a dark tyre roll (low-passed, never above
    # ~700 Hz) and a soft engine tone that drops in pitch as it goes by.
    count = int(length * RATE)
    out = []
    lp1 = lp2 = 0.0
    phase = 0.0
    for n in range(count):
        d = (n / count - 0.5) * 4
        near = 1.0 / (1.0 + d * d)
        edge = min(1.0, n / (0.3 * RATE), (count - n) / (0.3 * RATE))
        fc = 160 + 520 * near
        lp1 += coef(fc) * (rng.uniform(-1, 1) - lp1)
        lp2 += coef(fc) * (lp1 - lp2)
        f = engine * (1 + 0.05 * math.tanh(-d * 1.5))
        phase += 2 * math.pi * f / RATE
        tone = math.sin(phase) + 0.3 * math.sin(2 * phase)
        out.append(edge * near * (2.4 * lp2 + 0.05 * tone))
    return out

# Street traffic: single cars with quiet gaps between them.
for at, length, engine, loud, pan in [
        (0.6, 3.2, 92, 0.9, -0.7), (2.8, 2.6, 118, 0.6, 0.5), (8.4, 3.6, 84, 1.0, 0.3),
        (10.9, 2.4, 131, 0.55, -0.4), (13.6, 3.0, 99, 0.8, 0.7), (16.2, 2.8, 110, 0.7, -0.6),
        (21.0, 3.4, 88, 0.95, -0.2), (23.7, 2.5, 124, 0.6, 0.6), (26.0, 3.0, 95, 0.85, -0.5),
        (29.4, 3.3, 105, 0.8, 0.4)]:
    sound = car(length, engine)
    for n, v in enumerate(sound):
        add(int(at * RATE) + n, loud * v, pan * (n / len(sound) * 2 - 1) * 0.8 + pan * 0.2)

def horn(notes, step, loud):
    # A mellow two-tone horn far away: soft triangle-like tone, gentle attack.
    out = []
    for k, f in enumerate(notes):
        count = int(step * RATE)
        for n in range(count):
            t = n / RATE
            env = min(1.0, t / 0.03) * min(1.0, (count - n) / (0.06 * RATE))
            out.append(loud * env * (math.sin(2 * math.pi * f * t) - math.sin(6 * math.pi * f * t) / 9))
    return out

place(5.2, horn([349.2, 440.0], 0.22, 0.05), 0.6)
place(24.6, horn([392.0, 392.0], 0.14, 0.04), -0.5)

def chime(notes, loud):
    # A soft station chime: three sine bells with long tails.
    out = [0.0] * int((0.42 * len(notes) + 1.8) * RATE)
    for k, f in enumerate(notes):
        first = int(0.42 * k * RATE)
        for n in range(len(out) - first):
            t = n / RATE
            env = min(1.0, t / 0.005) * math.exp(-t / 0.55)
            out[first + n] += loud * env * (math.sin(2 * math.pi * f * t) + 0.2 * math.sin(4 * math.pi * f * t))
    return out

place(13.0, chime([659.3, 523.3, 392.0], 0.035), 0.2)

# Neon signs: a soft hum that flickers on for a moment, no crackle.
for at in (1.7, 9.9, 15.4, 22.8, 30.3):
    first = int(at * RATE)
    pan = rng.uniform(-0.8, 0.8)
    length = int(rng.uniform(0.4, 0.8) * RATE)
    for n in range(length):
        t = n / RATE
        flick = 1.0 if math.sin(2 * math.pi * 7 * t + at) > -0.3 else 0.4
        env = min(1.0, t / 0.04) * min(1.0, (length - n) / (0.1 * RATE)) * flick
        buzz = math.sin(2 * math.pi * 200 * t) + 0.4 * math.sin(2 * math.pi * 300 * t) + 0.15 * math.sin(2 * math.pi * 400 * t)
        add(first + n, 0.012 * env * buzz, pan)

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
    # Scale so the first maglev, at its closest, keeps the loudness the player
    # already liked; the softer street sounds follow from the mix itself.
    lo, hi = int(5.5 * RATE), int(7.5 * RATE)
    rms = (audible_rms(left[lo:hi]) + audible_rms(right[lo:hi])) / 2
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
    print("maglev rms %.3f, whole loop %.3f, peak before the limiter %.3f"
          % (rms * k, k * (audible_rms(left) + audible_rms(right)) / 2, peak * k))

if __name__ == "__main__":
    write("sounds/city_bed.wav", 0.16, 0.85)
