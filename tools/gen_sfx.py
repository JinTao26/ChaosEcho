"""纯 Python（无第三方依赖）程序化生成全部音效与循环 BGM，输出到 assets/audio/*.wav。"""
import math
import os
import random
import struct
import wave

SR = 22050
TAU = math.tau
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
rng = random.Random(7)


# ---------------- core helpers ----------------

def n_of(dur):
    return int(SR * dur)


def osc(kind, freq, n, duty=0.5):
    out = [0.0] * n
    ph = 0.0
    if callable(freq):
        for i in range(n):
            ph += freq(i / n) / SR
            p = ph % 1.0
            if kind == "sine":
                out[i] = math.sin(TAU * p)
            elif kind == "square":
                out[i] = 1.0 if p < duty else -1.0
            else:
                out[i] = 2.0 * p - 1.0
    else:
        inc = freq / SR
        for i in range(n):
            ph += inc
            p = ph % 1.0
            if kind == "sine":
                out[i] = math.sin(TAU * p)
            elif kind == "square":
                out[i] = 1.0 if p < duty else -1.0
            else:
                out[i] = 2.0 * p - 1.0
    return out


def sweep(f0, f1, dur):
    return lambda t: f0 * (f1 / f0) ** t


def env_ad(n, attack=0.005, decay=8.0):
    a = max(attack, 1e-4)
    return [min(1.0, (i / SR) / a) * math.exp(-(i / SR) * decay) for i in range(n)]


def noise(dur):
    n = n_of(dur)
    return [rng.uniform(-1.0, 1.0) for _ in range(n)]


def lowpass(x, k=8):
    if k <= 1:
        return x[:]
    out = [0.0] * len(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc += v
        if i >= k:
            acc -= x[i - k]
            out[i] = acc / k
        else:
            out[i] = acc / (i + 1)
    return out


def mul(a, b):
    return [x * y for x, y in zip(a, b)]


def add(a, b, gain=1.0):
    if len(a) < len(b):
        a = a + [0.0] * (len(b) - len(a))
    for i, v in enumerate(b):
        a[i] += v * gain
    return a


def add_at(out, seg, start, gain=1.0):
    end = min(len(out), start + len(seg))
    for i in range(start, end):
        out[i] += seg[i - start] * gain


def save(name, x, gain=0.8):
    peak = max(abs(v) for v in x) or 1.0
    s = gain / peak
    pcm = [max(-32767, min(32767, int(v * s * 32767))) for v in x]
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(struct.pack("<%dh" % len(pcm), *pcm))
    print(f"{name:14s} {len(pcm)/SR:5.2f}s")


# ---------------- SFX ----------------

def sfx_shoot_pistol():
    d = 0.11
    n = n_of(d)
    x = mul(osc("square", sweep(900, 360, d), n, 0.35), env_ad(n, 0.002, 30))
    x = add(x, mul(lowpass(noise(d), 4), env_ad(n, 0.001, 60)), 0.4)
    save("shoot_pistol", x, 0.55)


def sfx_shoot_shotgun():
    d = 0.24
    n = n_of(d)
    x = mul(lowpass(noise(d), 6), env_ad(n, 0.002, 16))
    x = add(x, mul(osc("sine", sweep(160, 60, d), n), env_ad(n, 0.002, 14)), 0.9)
    save("shoot_shotgun", x, 0.7)


def sfx_shoot_staff():
    d = 0.38
    n = n_of(d)
    fr = sweep(280, 760, d)
    x = mul(osc("sine", fr, n), env_ad(n, 0.01, 6))
    x = add(x, mul(osc("sine", lambda t: fr(t) * 2.01, n), env_ad(n, 0.01, 9)), 0.35)
    save("shoot_staff", x, 0.55)


def sfx_hit():
    d = 0.07
    n = n_of(d)
    x = mul(lowpass(noise(d), 2), env_ad(n, 0.001, 50))
    x = add(x, mul(osc("square", sweep(420, 220, d), n, 0.5), env_ad(n, 0.001, 40)), 0.6)
    save("hit", x, 0.5)


def sfx_enemy_die():
    d = 0.26
    n = n_of(d)
    x = mul(osc("square", sweep(520, 120, d), n, 0.5), env_ad(n, 0.003, 12))
    x = add(x, mul(lowpass(noise(d), 5), env_ad(n, 0.002, 18)), 0.6)
    save("enemy_die", x, 0.6)


def sfx_hurt():
    d = 0.3
    n = n_of(d)
    x = mul(osc("saw", sweep(300, 70, d), n), env_ad(n, 0.002, 9))
    x = add(x, mul(lowpass(noise(d), 3), env_ad(n, 0.001, 25)), 0.5)
    save("hurt", x, 0.7)


def sfx_dash():
    d = 0.22
    n = n_of(d)
    x = mul(lowpass(noise(d), 8), env_ad(n, 0.01, 8))
    mod = osc("sine", sweep(0.02, 0.2, d), n)
    save("dash", mul(x, mod), 0.5)


def sfx_pulse():
    d = 0.55
    n = n_of(d)
    x = mul(osc("sine", sweep(90, 320, d), n), env_ad(n, 0.01, 5))
    x = add(x, mul(lowpass(noise(d), 10), env_ad(n, 0.01, 7)), 0.7)
    save("pulse", x, 0.75)


def sfx_explosion():
    d = 0.7
    n = n_of(d)
    x = mul(lowpass(noise(d), 18), env_ad(n, 0.003, 5))
    x = add(x, mul(osc("sine", sweep(120, 35, d), n), env_ad(n, 0.003, 6)), 1.0)
    save("explosion", x, 0.85)


def sfx_pickup():
    d = 0.28
    n = n_of(d)
    fr = lambda t: 880.0 if t < 0.45 else 1320.0
    x = mul(osc("sine", fr, n), env_ad(n, 0.004, 10))
    x = add(x, mul(osc("square", lambda t: fr(t) * 2, n, 0.25), env_ad(n, 0.004, 14)), 0.3)
    save("pickup", x, 0.5)


def sfx_card():
    d = 0.3
    n = n_of(d)
    x = [0.0] * n
    for i, f in enumerate([660, 830, 990]):
        st = int(i * 0.06 * SR)
        ln = n - st
        seg = mul(osc("sine", float(f), ln), env_ad(ln, 0.004, 12))
        add_at(x, seg, st, 0.7)
    save("card", x, 0.55)


def sfx_wave():
    d = 0.55
    n = n_of(d)
    x = [0.0] * n
    for i, f in enumerate([392, 523]):
        st = int(i * 0.16 * SR)
        ln = n - st
        e = env_ad(ln, 0.01, 5)
        seg = [a * 0.6 + b for a, b in zip(osc("square", float(f), ln, 0.5), osc("sine", float(f), ln))]
        add_at(x, mul(seg, e), st, 0.6)
    save("wave", x, 0.6)


def sfx_boss_roar():
    d = 1.1
    n = n_of(d)
    fr = lambda t: 85 + 25 * math.sin(TAU * 7 * (t * d)) - 30 * t
    x = mul(osc("saw", fr, n), env_ad(n, 0.05, 2.2))
    x = add(x, mul(lowpass(noise(d), 25), env_ad(n, 0.05, 3)), 0.6)
    save("boss_roar", x, 0.85)


def _arp(name, freqs, step, d, decay, gain, saw_only=False, mix_sq=0.5):
    n = n_of(d)
    x = [0.0] * n
    for i, f in enumerate(freqs):
        st = int(i * step * SR)
        ln = n - st
        e = env_ad(ln, 0.01 if saw_only else 0.005, decay)
        if saw_only:
            s = osc("saw", float(f), ln)
        else:
            s = [a * mix_sq + b for a, b in zip(osc("square", float(f), ln, 0.5), osc("sine", float(f), ln))]
        add_at(x, mul(s, e), st, 0.5)
    save(name, x, gain)


def sfx_victory():
    _arp("victory", [523, 659, 784, 1046, 1318], 0.13, 1.4, 4.0, 0.65)


def sfx_defeat():
    _arp("defeat", [392, 330, 262, 196], 0.22, 1.3, 5.0, 0.65, saw_only=True)


def sfx_click():
    d = 0.06
    n = n_of(d)
    save("click", mul(osc("sine", 1100.0, n), env_ad(n, 0.001, 55)), 0.45)


def sfx_freeze():
    d = 0.35
    n = n_of(d)
    x = [0.0] * n
    for f in (1568, 2093, 2637):
        add_at(x, mul(osc("sine", float(f), n), env_ad(n, 0.004, 14)), 0, 1.0 / 3.0)
    save("freeze", x, 0.5)


def sfx_lightning():
    d = 0.28
    n = n_of(d)
    x = mul(mul(lowpass(noise(d), 2), [abs(v) for v in osc("saw", 60.0, n)]), env_ad(n, 0.001, 16))
    x = add(x, mul(osc("square", sweep(1800, 240, d), n, 0.2), env_ad(n, 0.001, 25)), 0.5)
    save("lightning", x, 0.55)


def make_bgm():
    bpm = 116.0
    beat = 60.0 / bpm
    bars = 16
    n = int(SR * beat * 4 * bars)
    out = [0.0] * n
    roots = [146.83, 116.54, 174.61, 130.81]
    chords = [
        [293.66, 349.23, 440.00],
        [233.08, 293.66, 349.23],
        [261.63, 349.23, 440.00],
        [261.63, 329.63, 392.00],
    ]
    arp_pat = [0, 1, 2, 1, 0, 2, 1, 2]
    for bar in range(bars):
        c = bar % 4
        root = roots[c]
        t0 = bar * 4 * beat
        # bass
        ln = int(beat * 0.45 * SR)
        e_bass = env_ad(ln, 0.01, 4.5)
        for i in range(8):
            st = int((t0 + i * beat * 0.5) * SR)
            f = root * (2.0 if i % 4 == 3 else 1.0)
            add_at(out, mul(osc("sine", f, ln), e_bass), st, 0.34)
        # arp lead
        ln = int(beat * 0.42 * SR)
        e_arp = env_ad(ln, 0.006, 7.0)
        for i in range(8):
            st = int((t0 + i * beat * 0.5) * SR)
            f = chords[c][arp_pat[i]]
            s = [a + 0.25 * b for a, b in zip(osc("sine", f, ln), osc("square", f, ln, 0.25))]
            add_at(out, mul(s, e_arp), st, 0.16)
        # pad
        st = int(t0 * SR)
        ln = int(beat * 4 * SR)
        pad = [0.0] * ln
        for f in chords[c]:
            add_at(pad, osc("sine", f * 0.5, ln), 0, 1.0 / 3.0)
        for i in range(ln):
            pad[i] *= min(1.0, i / (0.4 * SR)) * min(1.0, (ln - i) / (0.4 * SR))
        add_at(out, pad, st, 0.14)
        # drums
        for b in range(4):
            st = int((t0 + b * beat) * SR)
            lnk = int(0.16 * SR)
            e_k = env_ad(lnk, 0.002, 16)
            kick = mul(osc("sine", lambda t, lnk=lnk: 120.0 * math.exp(-(t * lnk / SR) * 18.0), lnk), e_k)
            add_at(out, kick, st, 0.30)
            if b % 2 == 1:
                lns = int(0.12 * SR)
                add_at(out, mul(lowpass(noise(0.12), 3), env_ad(lns, 0.002, 22)), st, 0.14)
            for h in (0.5, 0.75):
                st2 = int((t0 + (b + h) * beat) * SR)
                lnh = int(0.05 * SR)
                add_at(out, mul(noise(0.05), env_ad(lnh, 0.001, 70)), st2, 0.06)
    out = lowpass(out, 2)
    fade = int(0.03 * SR)
    for i in range(fade):
        g = i / fade
        out[i] *= g
        out[-1 - i] *= g
    peak = max(abs(v) for v in out) or 1.0
    s = 0.62 / peak
    pcm = [max(-32767, min(32767, int(v * s * 32767))) for v in out]
    with wave.open(os.path.join(OUT, "bgm.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(struct.pack("<%dh" % len(pcm), *pcm))
    print(f"bgm            {len(pcm)/SR:5.2f}s")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    sfx_shoot_pistol(); sfx_shoot_shotgun(); sfx_shoot_staff(); sfx_hit(); sfx_enemy_die()
    sfx_hurt(); sfx_dash(); sfx_pulse(); sfx_explosion(); sfx_pickup(); sfx_card(); sfx_wave()
    sfx_boss_roar(); sfx_victory(); sfx_defeat(); sfx_click(); sfx_freeze(); sfx_lightning()
    make_bgm()
