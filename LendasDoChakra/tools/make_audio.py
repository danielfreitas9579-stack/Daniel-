"""
make_audio.py — gera TODA a música e os efeitos sonoros do jogo por síntese.
Áudio 100% original, criado para o projeto (sem amostras de terceiros).
Uso: python3 tools/make_audio.py   ->  assets/audio/*.ogg
"""
import os
import numpy as np
import soundfile as sf

SR = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'audio')
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)

def t(sec):
    return np.arange(int(SR * sec)) / SR

def env(n, a=0.005, d=0.3, s=0.0, r=0.05, total=None):
    total = total or n / SR
    tt = np.arange(n) / SR
    e = np.where(tt < a, tt / max(a, 1e-6), np.exp(-(tt - a) / max(d, 1e-6)) * (1 - s) + s)
    rel = np.clip((total - tt) / max(r, 1e-6), 0, 1)
    return e * rel

def midi(m):
    return 440.0 * 2 ** ((m - 69) / 12)

def pluck(freq, dur, bright=0.5):
    """Karplus-Strong: som de corda dedilhada (lembra um koto)."""
    n = int(SR * dur)
    p = max(2, int(SR / freq))
    buf = rng.uniform(-1, 1, p)
    out = np.zeros(n)
    for i in range(n):
        out[i] = buf[i % p]
        buf[i % p] = (buf[i % p] * bright + buf[(i + 1) % p] * (1 - bright)) * 0.996
    return out

def pad(freq, dur, vol=0.2):
    tt = t(dur)
    s = sum(np.sin(2 * np.pi * freq * k * (1 + 0.002 * j) * tt) / k for j, k in enumerate([1, 2, 3]))
    return s * vol * env(len(tt), a=dur * 0.3, d=dur, s=0.8, r=dur * 0.3)

def flute(freq, dur, vol=0.25):
    tt = t(dur)
    vib = 1 + 0.006 * np.sin(2 * np.pi * 5 * tt)
    s = np.sin(2 * np.pi * freq * vib * tt) + 0.25 * np.sin(4 * np.pi * freq * tt)
    noise = rng.normal(0, 0.05, len(tt))
    return (s + noise) * vol * env(len(tt), a=0.06, d=dur, s=0.85, r=0.12)

def drum(dur=0.5, f0=110, f1=45, vol=0.9, noise=0.2):
    tt = t(dur)
    f = f1 + (f0 - f1) * np.exp(-tt * 18)
    ph = 2 * np.pi * np.cumsum(f) / SR
    s = np.sin(ph) * np.exp(-tt * 7) + rng.normal(0, 1, len(tt)) * noise * np.exp(-tt * 30)
    return s * vol

def hat(dur=0.08, vol=0.15):
    tt = t(dur)
    n = rng.normal(0, 1, len(tt))
    n = np.diff(n, prepend=0)  # agudo
    return n * np.exp(-tt * 60) * vol

def mix_at(track, sig, sec):
    i = int(sec * SR)
    j = min(len(track), i + len(sig))
    if i < len(track):
        track[i:j] += sig[:j - i]

def master(x, peak=0.85):
    x = np.tanh(x * 1.2)
    m = np.max(np.abs(x)) or 1
    return (x / m * peak).astype(np.float32)

def reverb(x, amt=0.25):
    out = x.copy()
    for dly, g in [(0.031, 0.5), (0.047, 0.4), (0.071, 0.33), (0.113, 0.25), (0.163, 0.18)]:
        k = int(dly * SR)
        out[k:] += x[:-k] * g * amt * 2
    return out

def save(name, x, loop_seconds=None):
    sf.write(os.path.join(OUT, name + '.ogg'), master(x), SR, format='OGG', subtype='VORBIS')
    print('OK', name)

# escala pentatônica "in" (sabor japonês, original) e maior
IN = [0, 1, 5, 7, 8]
MAJ = [0, 2, 4, 7, 9]

def scale_note(root, sc, idx):
    o, k = divmod(idx, len(sc))
    return root + sc[k] + 12 * o

def compose(name, bpm, bars, root, sc, chords, melody_density, drums, lead='pluck', lead_oct=12, intensity=1.0, seed=1):
    r = np.random.default_rng(seed)
    beat = 60 / bpm
    total = bars * 4 * beat
    tr = np.zeros(int(total * SR) + SR)
    # acordes (pad)
    for b in range(bars):
        deg = chords[b % len(chords)]
        for iv in (0, 2, 4):
            f = midi(scale_note(root - 12, sc, deg + iv))
            mix_at(tr, pad(f, 4 * beat, vol=0.07 * intensity), b * 4 * beat)
        # baixo
        mix_at(tr, pluck(midi(scale_note(root - 24, sc, deg)), 2 * beat, 0.3) * 0.5, b * 4 * beat)
        mix_at(tr, pluck(midi(scale_note(root - 24, sc, deg)), 2 * beat, 0.3) * 0.35, b * 4 * beat + 2 * beat)
    # melodia (motivo que se repete com variação)
    motif = [int(x) for x in r.integers(0, 7, 8)]
    for b in range(bars):
        for st in range(8):
            if r.random() > melody_density:
                continue
            idx = motif[st] + (2 if (b // 4) % 2 else 0) + chords[b % len(chords)] % 2
            f = midi(scale_note(root + lead_oct, sc, idx))
            when = b * 4 * beat + st * beat / 2
            if lead == 'pluck':
                mix_at(tr, pluck(f, beat * 1.5, 0.55) * 0.42, when)
            else:
                dur = beat * (1 if r.random() < 0.6 else 1.5)
                mix_at(tr, flute(f, dur, 0.17), when)
    # percussão
    if drums:
        for b in range(bars):
            for st in range(16):
                when = b * 4 * beat + st * beat / 4
                if drums == 'taiko':
                    if st in (0, 6, 8, 11):
                        mix_at(tr, drum(0.6, 95, 40, 0.75 * intensity), when)
                    if st in (4, 12):
                        mix_at(tr, drum(0.25, 220, 120, 0.35 * intensity, 0.5), when)
                    if st % 2 == 0:
                        mix_at(tr, hat(0.05, 0.06 * intensity), when)
                elif drums == 'soft':
                    if st in (0, 10):
                        mix_at(tr, drum(0.5, 80, 45, 0.35), when)
                    if st in (4, 12):
                        mix_at(tr, hat(0.06, 0.07), when)
                elif drums == 'boss':
                    if st in (0, 3, 6, 8, 10, 11, 14):
                        mix_at(tr, drum(0.5, 100, 38, 0.8), when)
                    if st in (4, 12):
                        mix_at(tr, drum(0.3, 260, 130, 0.5, 0.7), when)
                    mix_at(tr, hat(0.04, 0.07), when)
    tr = tr[:int(total * SR)]
    # cruzamento suave no fim para o loop não estalar
    fade = int(0.05 * SR)
    tr[-fade:] *= np.linspace(1, 0, fade)
    tr[:fade] *= np.linspace(0, 1, fade)
    save(name, reverb(tr, 0.3))

compose('music_menu', 72, 16, 62, IN, [0, 3, 1, 4], 0.45, None, lead='flute', seed=3)
compose('music_vila', 92, 16, 60, MAJ, [0, 3, 4, 2], 0.55, 'soft', lead='pluck', seed=5)
compose('music_noite', 80, 16, 57, IN, [0, 1, 3, 2], 0.35, 'soft', lead='flute', seed=11)
compose('music_bosque', 84, 16, 57, IN, [0, 2, 3, 1], 0.4, 'soft', lead='flute', seed=9)
compose('music_templo', 70, 16, 55, IN, [0, 1, 0, 3], 0.25, None, lead='pluck', seed=13)
compose('music_brasa', 96, 16, 50, IN, [0, 3, 1, 0], 0.45, 'taiko', lead='flute', intensity=0.85, seed=25)
compose('music_neve', 66, 16, 62, MAJ, [0, 3, 2, 4], 0.3, None, lead='flute', lead_oct=12, intensity=0.75, seed=31)
compose('music_combate', 132, 16, 57, IN, [0, 3, 1, 4], 0.7, 'taiko', lead='pluck', intensity=1.1, seed=17)
compose('music_chefe', 148, 16, 52, IN, [0, 1, 3, 1], 0.75, 'boss', lead='pluck', lead_oct=12, intensity=1.2, seed=21)

# ------------------------------------------------------------------ efeitos
def sweep(f0, f1, dur, kind='sin', vol=0.5, noise=0.0):
    tt = t(dur)
    f = f0 * (f1 / f0) ** (tt / dur)
    ph = 2 * np.pi * np.cumsum(f) / SR
    s = np.sin(ph) if kind == 'sin' else np.sign(np.sin(ph)) * 0.6
    s = s + rng.normal(0, 1, len(tt)) * noise
    return s * vol * env(len(tt), a=0.004, d=dur * 0.5, s=0.2, r=dur * 0.3)

def whoosh(dur=0.25, vol=0.6, hi=False):
    tt = t(dur)
    n = rng.normal(0, 1, len(tt))
    # filtro simples variando com o tempo
    out = np.zeros_like(n); a = 0.0
    for i in range(len(n)):
        c = 0.05 + 0.5 * np.sin(np.pi * i / len(n)) * (1.5 if hi else 1)
        a += c * (n[i] - a)
        out[i] = a
    return out * vol * np.sin(np.pi * tt / dur)

def A(*sigs):
    n = max(len(x) for x in sigs)
    o = np.zeros(n)
    for x in sigs:
        o[:len(x)] += x
    return o

def save_sfx(name, x):
    sf.write(os.path.join(OUT, name + '.ogg'), master(x, 0.9), SR, format='OGG', subtype='VORBIS')
    print('OK', name)

save_sfx('sfx_slash', whoosh(0.18, 0.9, True))
save_sfx('sfx_slash2', A(whoosh(0.22, 0.9, True), sweep(1400, 500, 0.12, vol=0.15)))
save_sfx('sfx_hit', A(drum(0.18, 240, 80, 0.8, 0.8), sweep(900, 300, 0.08, 'sq', 0.15)))
save_sfx('sfx_crit', A(drum(0.22, 300, 90, 0.9, 1.0), sweep(2400, 800, 0.18, vol=0.35)))
save_sfx('sfx_block', A(sweep(1800, 1700, 0.25, vol=0.4), sweep(2700, 2600, 0.2, vol=0.25), hat(0.1, 0.4)))
save_sfx('sfx_dodge', whoosh(0.3, 0.7))
save_sfx('sfx_blink', A(sweep(400, 2400, 0.22, vol=0.4, noise=0.15), whoosh(0.2, 0.4, True)))
save_sfx('sfx_wind', A(whoosh(0.45, 0.8, True), sweep(700, 1600, 0.4, vol=0.15)))
save_sfx('sfx_orb', A(sweep(300, 900, 0.35, vol=0.4), sweep(600, 1800, 0.35, vol=0.15)))
save_sfx('sfx_explosion', A(drum(0.9, 120, 30, 1.0, 0.9), whoosh(0.6, 0.5)))
save_sfx('sfx_pulse', A(sweep(120, 60, 1.0, vol=0.8, noise=0.2), sweep(800, 2400, 0.6, vol=0.25), drum(1.0, 90, 30, 0.8, 0.4)))
save_sfx('sfx_hurt', A(drum(0.2, 180, 70, 0.6, 0.6), sweep(500, 200, 0.15, 'sq', 0.15)))
save_sfx('sfx_jump', whoosh(0.18, 0.5))
save_sfx('sfx_land', drum(0.15, 120, 60, 0.4, 0.6))
save_sfx('sfx_coin', A(sweep(1500, 1500, 0.07, 'sq', 0.25), np.concatenate([np.zeros(int(0.06 * SR)), sweep(2000, 2000, 0.12, 'sq', 0.25)])))
save_sfx('sfx_pickup', sweep(700, 1600, 0.18, vol=0.4))
save_sfx('sfx_ui', sweep(900, 700, 0.05, vol=0.35))
save_sfx('sfx_ui_ok', sweep(700, 1200, 0.1, vol=0.35))
save_sfx('sfx_error', sweep(260, 180, 0.18, 'sq', 0.3))
save_sfx('sfx_arrow', A(whoosh(0.2, 0.6, True), sweep(1200, 900, 0.1, vol=0.1)))
save_sfx('sfx_slam', A(drum(0.8, 90, 28, 1.0, 1.0), whoosh(0.5, 0.6)))
save_sfx('sfx_roar', sweep(140, 90, 1.2, 'sq', 0.5, noise=0.4))
save_sfx('sfx_enemy_die', sweep(600, 120, 0.4, vol=0.4, noise=0.2))
save_sfx('sfx_chest', A(sweep(400, 900, 0.3, vol=0.3), np.concatenate([np.zeros(int(0.2 * SR)), sweep(1200, 1800, 0.3, vol=0.3)])))
lv = np.zeros(int(1.4 * SR))
for i, m in enumerate([72, 76, 79, 84]):
    mix_at(lv, pluck(midi(m), 0.9, 0.6) * 0.6 + pad(midi(m), 0.9, 0.08), i * 0.12)
save_sfx('sfx_levelup', reverb(lv, 0.4))
qd = np.zeros(int(1.2 * SR))
for i, m in enumerate([67, 71, 74, 79]):
    mix_at(qd, pluck(midi(m), 0.8, 0.6) * 0.5, i * 0.1)
save_sfx('sfx_quest', reverb(qd, 0.4))
