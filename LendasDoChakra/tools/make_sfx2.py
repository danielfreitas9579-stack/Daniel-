"""
make_sfx2.py — efeitos sonoros "de anime" mais encorpados + sons de ambiente por região.
100% sintetizado (sem amostras de terceiros). Determinístico (semente fixa).
Substitui os efeitos de combate principais de make_audio.py e cria novos.
Uso: python3 tools/make_sfx2.py   ->  assets/audio/sfx_*.ogg e amb_*.ogg
"""
import os
import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfilt

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'audio')
rng = np.random.default_rng(1234)


def T(sec):
    return np.arange(int(SR * sec)) / SR


def noise(sec):
    return rng.normal(0, 1, int(SR * sec))


def bp(x, lo, hi, order=2):
    return sosfilt(butter(order, [lo, hi], 'bandpass', fs=SR, output='sos'), x)


def lp(x, f, order=2):
    return sosfilt(butter(order, f, 'lowpass', fs=SR, output='sos'), x)


def hp(x, f, order=2):
    return sosfilt(butter(order, f, 'highpass', fs=SR, output='sos'), x)


def adsr(n, a=0.005, d=0.2, s=0.0, r=0.05):
    tt = np.arange(n) / SR
    total = n / SR
    e = np.where(tt < a, tt / max(a, 1e-6), s + (1 - s) * np.exp(-(tt - a) / max(d, 1e-6)))
    return e * np.clip((total - tt) / max(r, 1e-6), 0, 1)


def sweep(f0, f1, sec, shape='sin'):
    tt = T(sec)
    f = f0 * (f1 / f0) ** (tt / sec)
    ph = 2 * np.pi * np.cumsum(f) / SR
    if shape == 'saw':
        return 2 * ((ph / (2 * np.pi)) % 1.0) - 1
    if shape == 'sq':
        return np.sign(np.sin(ph))
    return np.sin(ph)


def moving_bp(x, f0, f1, q=3.0, steps=24):
    """Filtro passa-banda que desliza de f0 a f1 (som de corte no ar)."""
    out = np.zeros_like(x)
    n = len(x)
    seg = n // steps + 1
    for i in range(steps):
        a, b = i * seg, min(n, (i + 1) * seg + 512)
        if a >= n:
            break
        f = f0 * (f1 / f0) ** (i / max(1, steps - 1))
        lo, hi = max(40, f / (1 + 1 / q)), min(SR / 2 - 100, f * (1 + 1 / q))
        y = bp(x[max(0, a - 512):b], lo, hi)
        y = y[(a - max(0, a - 512)):]
        w = np.ones(len(y))
        ramp = min(512, len(y))
        w[-ramp:] = np.linspace(1, 0, ramp)
        out[a:a + len(y)] += y * w
    return out


def boom(sec=1.2, f0=90, f1=32, vol=1.0):
    tt = T(sec)
    f = f1 + (f0 - f1) * np.exp(-tt * 9)
    ph = 2 * np.pi * np.cumsum(f) / SR
    body = np.sin(ph) * np.exp(-tt * 3.5)
    crack = hp(noise(sec), 900) * np.exp(-tt * 28) * 0.6
    rumble = lp(noise(sec), 180) * np.exp(-tt * 2.2) * 1.4
    return (body + crack + rumble) * vol


def shimmer(sec, base=1200, n=6, vol=0.25):
    tt = T(sec)
    s = np.zeros_like(tt)
    for k in range(n):
        f = base * (1.5 ** (k * 0.5)) * (1 + 0.004 * k)
        s += np.sin(2 * np.pi * f * tt + rng.uniform(0, 6)) * (0.5 + 0.5 * np.sin(2 * np.pi * (3 + k) * tt))
    return s / n * vol


def reverb(x, amt=0.35, length=0.9):
    """Reverberação simples por convolução com ruído decaindo."""
    ir_t = T(length)
    ir = rng.normal(0, 1, len(ir_t)) * np.exp(-ir_t * 6)
    ir = lp(ir, 6000)
    ir[0] = 0
    wet = np.convolve(x, ir) * 0.05
    y = np.zeros(len(wet))
    y[: len(x)] += x
    return y + wet * amt


def mix(*parts):
    n = max(len(p) for p, _ in parts)
    o = np.zeros(n)
    for p, at in parts:
        i = int(at * SR)
        j = min(n, i + len(p))
        if i < n:
            o[i:j] += p[: j - i]
    return o


def save(name, x, peak=0.92, loop=False):
    x = np.asarray(x, dtype=np.float64)
    if loop:
        # cruza o fim com o começo para o laço não estalar
        k = int(0.5 * SR)
        x[:k] = x[:k] * np.linspace(0, 1, k) + x[-k:] * np.linspace(1, 0, k)
        x = x[:-k]
    else:
        f = min(len(x), int(0.02 * SR))
        x[-f:] *= np.linspace(1, 0, f)
    x = np.tanh(x * 1.1)
    m = np.max(np.abs(x)) or 1.0
    sf.write(os.path.join(OUT, name + '.ogg'), (x / m * peak).astype(np.float32), SR, format='OGG', subtype='VORBIS')
    print('OK', name)


# ------------------------------------------------------------------ combate
def slash(sec=0.22, f0=5000, f1=900, vol=1.0):
    n = noise(sec)
    s = moving_bp(n, f0, f1, q=2.5) * adsr(len(n), 0.01, sec * 0.5, 0, 0.04)
    ring = sweep(2600, 1800, sec) * adsr(len(n), 0.002, 0.08) * 0.12
    return (s + ring) * vol


save('sfx_slash', slash(0.2))
save('sfx_slash2', mix((slash(0.26, 6000, 700), 0), (slash(0.18, 3500, 1200, 0.5), 0.04)))
hit = mix((boom(0.35, 220, 70, 0.8), 0), (hp(noise(0.08), 1500) * adsr(int(0.08 * SR), 0.001, 0.02) * 0.9, 0),
          (sweep(1200, 400, 0.12) * adsr(int(0.12 * SR), 0.001, 0.04) * 0.3, 0))
save('sfx_hit', hit)
crit = mix((boom(0.5, 300, 60, 1.0), 0), (hp(noise(0.12), 2000) * adsr(int(0.12 * SR), 0.001, 0.03), 0),
           (shimmer(0.5, 1800, 5, 0.5) * adsr(int(0.5 * SR), 0.005, 0.2), 0.02), (sweep(3000, 900, 0.25) * 0.25 * adsr(int(0.25 * SR), 0.001, 0.1), 0))
save('sfx_crit', reverb(crit, 0.4, 0.6))
blk = mix((sweep(2100, 2050, 0.5) * adsr(int(0.5 * SR), 0.001, 0.12) * 0.5, 0), (sweep(3150, 3100, 0.4) * adsr(int(0.4 * SR), 0.001, 0.09) * 0.3, 0),
          (hp(noise(0.06), 2500) * adsr(int(0.06 * SR), 0.001, 0.02), 0), (boom(0.2, 200, 120, 0.3), 0))
save('sfx_block', reverb(blk, 0.3, 0.5))
save('sfx_dodge', moving_bp(noise(0.3), 800, 3500, 2.0) * adsr(int(0.3 * SR), 0.05, 0.12, 0, 0.08))
# técnicas
wind = mix((moving_bp(noise(0.7), 600, 6000, 1.6) * adsr(int(0.7 * SR), 0.03, 0.35, 0, 0.15) * 1.2, 0),
           (slash(0.35, 7000, 1500, 0.7), 0.08), (shimmer(0.6, 2200, 6, 0.25) * adsr(int(0.6 * SR), 0.02, 0.3), 0.05))
save('sfx_wind', reverb(wind, 0.35, 0.8))
tt = T(0.9)
orb = mix((sweep(180, 720, 0.9, 'saw') * adsr(len(tt), 0.2, 0.6, 0.3, 0.2) * 0.25, 0),
          (lp(sweep(90, 360, 0.9, 'saw'), 1200) * 0.4 * adsr(len(tt), 0.15, 0.6, 0.3, 0.2), 0),
          (shimmer(0.9, 900, 7, 0.45) * adsr(len(tt), 0.3, 0.6, 0.2, 0.2), 0))
save('sfx_orb', reverb(orb, 0.4, 0.8))
zap = np.zeros(int(0.5 * SR))
for i in range(5):
    seg = hp(noise(0.03), 2500) * 1.4
    zap[int(i * 0.035 * SR): int(i * 0.035 * SR) + len(seg)] += seg[: len(zap) - int(i * 0.035 * SR)]
blink = mix((zap, 0), (sweep(300, 3200, 0.25) * adsr(int(0.25 * SR), 0.003, 0.1) * 0.35, 0), (boom(0.35, 160, 60, 0.5), 0.03))
save('sfx_blink', reverb(blink, 0.35, 0.6))
pulse = mix((boom(1.8, 110, 28, 1.3), 0.0), (sweep(90, 40, 1.6) * adsr(int(1.6 * SR), 0.01, 0.9) * 0.8, 0),
            (shimmer(1.4, 700, 8, 0.6) * adsr(int(1.4 * SR), 0.02, 0.8), 0), (moving_bp(noise(1.2), 300, 5000, 1.4) * adsr(int(1.2 * SR), 0.01, 0.5) * 0.8, 0.02))
save('sfx_pulse', reverb(pulse, 0.5, 1.4))
expl = mix((boom(1.6, 100, 26, 1.4), 0), (lp(noise(1.2), 2500) * adsr(int(1.2 * SR), 0.003, 0.35) * 0.9, 0),
           (hp(noise(0.15), 3000) * adsr(int(0.15 * SR), 0.001, 0.05) * 0.8, 0))
save('sfx_explosion', reverb(expl, 0.45, 1.2))
slam = mix((boom(1.3, 70, 22, 1.5), 0), (lp(noise(0.9), 900) * adsr(int(0.9 * SR), 0.002, 0.3) * 1.2, 0),
           (bp(noise(0.6), 200, 1200) * adsr(int(0.6 * SR), 0.05, 0.25) * 0.6, 0.06))
save('sfx_slam', reverb(slam, 0.4, 1.0))
# novos efeitos
lance = mix((sweep(400, 1600, 0.5, 'saw') * adsr(int(0.5 * SR), 0.01, 0.3) * 0.25, 0), (shimmer(0.7, 1500, 7, 0.5) * adsr(int(0.7 * SR), 0.005, 0.4), 0),
            (moving_bp(noise(0.6), 2000, 8000, 2) * adsr(int(0.6 * SR), 0.005, 0.25) * 0.9, 0), (boom(0.8, 140, 40, 0.8), 0.15))
save('sfx_lance', reverb(lance, 0.45, 1.0))
charge = mix((sweep(120, 900, 1.4, 'saw') * adsr(int(1.4 * SR), 1.0, 0.3, 0.8, 0.15) * 0.22, 0),
             (shimmer(1.4, 600, 8, 0.5) * np.linspace(0.1, 1, int(1.4 * SR)), 0), (lp(noise(1.4), 400) * np.linspace(0, 0.8, int(1.4 * SR)), 0))
save('sfx_charge', reverb(charge, 0.35, 0.8))
secret = mix((charge[: int(0.6 * SR)], 0), (slash(0.4, 9000, 600, 1.2), 0.55), (boom(2.0, 120, 24, 1.5), 0.62),
             (shimmer(1.6, 2400, 9, 0.7) * adsr(int(1.6 * SR), 0.01, 0.9), 0.6))
save('sfx_secret', reverb(secret, 0.55, 1.6))
save('sfx_whoosh_big', reverb(moving_bp(noise(0.6), 300, 2500, 1.5) * adsr(int(0.6 * SR), 0.12, 0.3, 0, 0.1) * 1.2, 0.3, 0.6))
fire = mix((lp(noise(1.0), 1800) * adsr(int(1.0 * SR), 0.05, 0.5) * 0.9, 0), (bp(noise(1.0), 80, 300) * adsr(int(1.0 * SR), 0.1, 0.6) * 1.0, 0))
save('sfx_fire', reverb(fire, 0.3, 0.8))
ice = np.zeros(int(0.7 * SR))
for i in range(9):
    at = int(rng.uniform(0, 0.25) * SR)
    seg = bp(noise(0.05), 2500 + i * 300, 6000 + i * 500) * adsr(int(0.05 * SR), 0.001, 0.015)
    ice[at:at + len(seg)] += seg * rng.uniform(0.4, 1.0)
ring = sweep(3200, 2400, 0.6) * adsr(int(0.6 * SR), 0.001, 0.2) * 0.2
ice[: len(ring)] += ring
save('sfx_ice', reverb(ice, 0.4, 0.8))
shadow = mix((lp(sweep(220, 70, 0.9, 'saw'), 900) * adsr(int(0.9 * SR), 0.1, 0.5) * 0.5, 0), (moving_bp(noise(0.9), 3000, 300, 2) * adsr(int(0.9 * SR), 0.05, 0.4) * 0.8, 0))
save('sfx_shadow', reverb(shadow, 0.5, 1.0))
roar = mix((lp(sweep(130, 85, 1.4, 'saw'), 900) * adsr(int(1.4 * SR), 0.08, 0.9, 0.3, 0.3) * 0.8, 0),
           (bp(noise(1.4), 150, 1500) * adsr(int(1.4 * SR), 0.1, 0.9, 0.3, 0.3) * 0.7, 0), (boom(0.6, 80, 40, 0.5), 0))
save('sfx_roar', reverb(roar, 0.4, 1.0))
die = mix((sweep(700, 120, 0.6, 'saw') * adsr(int(0.6 * SR), 0.005, 0.3) * 0.2, 0), (moving_bp(noise(0.7), 2000, 200, 2) * adsr(int(0.7 * SR), 0.01, 0.35) * 0.9, 0),
          (shimmer(0.7, 1400, 5, 0.25) * adsr(int(0.7 * SR), 0.01, 0.3), 0.05))
save('sfx_enemy_die', reverb(die, 0.35, 0.8))
save('sfx_hurt', mix((boom(0.3, 200, 80, 0.7), 0), (bp(noise(0.18), 400, 2500) * adsr(int(0.18 * SR), 0.001, 0.06) * 0.8, 0)))
step = lp(noise(0.08), 900) * adsr(int(0.08 * SR), 0.002, 0.025)
save('sfx_step', step * 0.8)
save('sfx_step_snow', bp(noise(0.12), 500, 4000) * adsr(int(0.12 * SR), 0.01, 0.05) * 0.8)
bell = np.zeros(int(2.5 * SR))
for k, (f, g) in enumerate([(523, 1.0), (1046, 0.5), (1318, 0.35), (1568, 0.25), (2093, 0.15)]):
    bell += np.sin(2 * np.pi * f * T(2.5)) * g * np.exp(-T(2.5) * (1.5 + k))
save('sfx_chapter', reverb(bell, 0.5, 1.5))

# ------------------------------------------------------------------ ambiente (laços de 12 s)
L = 12.5
wind_bed = lp(noise(L), 700) * (0.6 + 0.4 * np.sin(2 * np.pi * T(L) / 6.25))
wind_hi = bp(noise(L), 900, 2600) * (0.25 + 0.25 * np.sin(2 * np.pi * T(L) / 4.17 + 1))
save('amb_neve', wind_bed + wind_hi * 0.6, 0.5, loop=True)
lava = lp(noise(L), 160) * 1.4
for i in range(26):
    at = rng.uniform(0, L - 0.4)
    pop = bp(noise(0.06), 300, 1800) * adsr(int(0.06 * SR), 0.001, 0.02) * rng.uniform(0.2, 0.6)
    lava[int(at * SR): int(at * SR) + len(pop)] += pop
save('amb_brasa', lava, 0.5, loop=True)
forest = lp(noise(L), 500) * 0.25
for i in range(14):
    at = rng.uniform(0, L - 1.0)
    f = rng.uniform(2600, 4200)
    chirp = np.concatenate([sweep(f, f * 1.25, 0.07) * adsr(int(0.07 * SR), 0.005, 0.03) for _ in range(rng.integers(2, 5))])
    forest[int(at * SR): int(at * SR) + len(chirp)] += chirp * 0.18
save('amb_bosque', forest, 0.45, loop=True)
night = lp(noise(L), 400) * 0.2
cr = np.sin(2 * np.pi * 4300 * T(L)) * (np.sin(2 * np.pi * 28 * T(L)) > 0.4) * (0.5 + 0.5 * np.sin(2 * np.pi * T(L) / 1.04))
save('amb_noite', night + cr * 0.06, 0.45, loop=True)
vila = lp(noise(L), 450) * 0.3 + bp(noise(L), 1500, 4000) * 0.03
save('amb_vila', vila, 0.4, loop=True)
temple = lp(noise(L), 220) * 0.6
for i in range(8):
    at = rng.uniform(0, L - 2.0)
    drip = sweep(1800, 900, 0.05) * adsr(int(0.05 * SR), 0.001, 0.02) * 0.4
    temple[int(at * SR): int(at * SR) + len(drip)] += drip
save('amb_templo', reverb(temple, 0.6, 1.5)[: int(L * SR)], 0.45, loop=True)
