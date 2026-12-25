#!/usr/bin/env python3
# Generate procedural textures + synthesized SFX for the FPS V1.
# Run from project root: python3 tools/gen_assets.py
# All outputs are generated here (no external assets).
import math, random, struct, wave
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent
random.seed(1337)

def make_textures():
    from PIL import Image, ImageDraw
    out = ROOT / "assets" / "textures"
    out.mkdir(parents=True, exist_ok=True)
    def noise_img(size, base, specks, blotch_n=900, speck_n=9000, lines=0):
        img = Image.new("RGB", (size, size), base)
        px = img.load()
        for _ in range(speck_n):
            x, y = random.randrange(size), random.randrange(size)
            c = random.choice(specks)
            px[x, y] = c
            if random.random() < 0.3 and x + 1 < size:
                px[x + 1, y] = c
        d = ImageDraw.Draw(img)
        for _ in range(blotch_n):
            x, y = random.randrange(size), random.randrange(size)
            r = random.randrange(3, 12)
            c = random.choice(specks)
            d.ellipse([x - r, y - r // 2, x + r, y + r // 2], fill=c)
        if lines:
            for i in range(lines):
                y = i * size // lines
                d.line([0, y, size, y], fill=(0, 0, 0), width=3)
        return img
    g = noise_img(512, (104, 94, 74), [(96,86,66),(112,100,80),(88,80,60),(120,108,86),(100,92,70)], 700, 26000)
    g.save(out / "ground.png")
    c = noise_img(512, (138, 140, 134), [(124,126,120),(150,152,146),(112,114,108),(160,158,148)], 500, 7000, lines=2)
    c.save(out / "concrete.png")
    img = Image.new("RGB", (512, 512), (122, 92, 56))
    d = ImageDraw.Draw(img)
    for row in range(4):
        y0 = row * 128
        shade = random.choice([(130,98,58),(114,86,52),(138,104,62)])
        d.rectangle([0, y0, 512, y0 + 128], fill=shade)
        for _ in range(60):
            yy = y0 + random.randrange(6, 122)
            d.line([0, yy, 512, yy + random.randrange(-3, 4)], fill=(96, 70, 40), width=1)
        d.line([0, y0, 512, y0], fill=(60, 44, 24), width=6)
    d.rectangle([8, 8, 504, 504], outline=(66, 50, 28), width=26)
    d.line([8, 8, 504, 504], fill=(66, 50, 28), width=22)
    d.line([504, 8, 8, 504], fill=(66, 50, 28), width=22)
    img.save(out / "crate.png")
    m = noise_img(512, (86, 92, 70), [(74,80,60),(98,104,80),(64,70,52)], 260, 5000)
    d = ImageDraw.Draw(m)
    for _ in range(26):
        x, y = random.randrange(512), random.randrange(512)
        d.line([x, y, x + random.randrange(-40, 40), y + random.randrange(-8, 8)], fill=(150, 150, 138), width=1)
    for x in (26, 486):
        for y in range(26, 512, 64):
            d.ellipse([x - 7, y - 7, x + 7, y + 7], fill=(52, 56, 44), outline=(150, 150, 138))
    m.save(out / "metal.png")
    s = noise_img(256, (154, 134, 94), [(140,120,82),(168,148,108),(128,110,74)], 500, 6000)
    s.save(out / "sandbag.png")
    print("textures done")

SR = 22050

def write_wav(path, samples):
    path.parent.mkdir(parents=True, exist_ok=True)
    frames = b"".join(struct.pack("<h", int(max(-1.0, min(1.0, s)) * 32767)) for s in samples)
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(frames)

def burst(dur, decay, tail_freq=0.0, tail_amp=0.0, seed=1):
    rnd = random.Random(seed)
    n = int(dur * SR)
    out = []
    lp = 0.0
    for i in range(n):
        t = i / SR
        white = rnd.uniform(-1, 1)
        lp += 0.35 * (white - lp)
        s = (0.7 * white + 0.7 * lp) * math.exp(-decay * t)
        if tail_freq:
            s += tail_amp * math.sin(2 * math.pi * tail_freq * t) * math.exp(-decay * 0.55 * t)
        out.append(s)
    return out

def clicks(times_amplitudes, dur=0.8):
    out = [0.0] * int(dur * SR)
    for (t0, amp) in times_amplitudes:
        seg = burst(0.09, 55.0, seed=int(t0 * 997) + 3)
        start = int(t0 * SR)
        for i, v in enumerate(seg):
            if start + i < len(out):
                out[start + i] += v * amp
    return out

def tone(dur, freq0, freq1, amp=0.5, decay=8.0, square=False):
    n = int(dur * SR)
    out = []
    for i in range(n):
        t = i / SR
        f = freq0 + (freq1 - freq0) * (t / dur)
        s = math.sin(2 * math.pi * f * t)
        if square:
            s = 0.7 * (1 if s >= 0 else -1) * abs(s) ** 0.5
        out.append(amp * s * math.exp(-decay * t))
    return out

def make_audio():
    out = ROOT / "assets" / "audio"
    write_wav(out / "shot.wav", burst(0.28, 16.0, tail_freq=110, tail_amp=0.9, seed=7))
    write_wav(out / "enemy_shot.wav", burst(0.30, 13.0, tail_freq=95, tail_amp=0.8, seed=11))
    write_wav(out / "reload.wav", clicks([(0.02, 0.9), (0.28, 0.7), (0.55, 1.0), (0.72, 0.6)], 0.95))
    write_wav(out / "empty_click.wav", clicks([(0.0, 0.8)], 0.12))
    write_wav(out / "hit.wav", tone(0.09, 950, 700, 0.4, 30.0))
    write_wav(out / "hurt.wav", tone(0.18, 210, 120, 0.55, 14.0, square=True))
    write_wav(out / "death.wav", tone(0.55, 320, 60, 0.5, 5.0))
    write_wav(out / "ui_click.wav", tone(0.06, 660, 520, 0.35, 40.0))
    step = [v * 0.55 for v in burst(0.09, 30.0, seed=23)]
    write_wav(out / "footstep.wav", step)
    print("audio done")

if __name__ == "__main__":
    make_textures()
    make_audio()
    print("done")
