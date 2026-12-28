"""生成 Android 启动图标（导出前运行一次：python3 tools/gen_icons.py）
与游戏内美术一致：墨线描边的卡通主角 + 小焰宠物 + 星点。
"""
import math
from PIL import Image, ImageDraw

SS = 2  # supersample factor
INK = (34, 28, 48, 255)
BG = (29, 58, 46, 255)
GRASS = (58, 122, 82, 255)
GRASS_L = (74, 146, 98, 255)


def draw_icon(size, transparent_bg):
    S = size * SS
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0) if transparent_bg else BG)
    d = ImageDraw.Draw(img)
    k = S / 1024.0
    if not transparent_bg:
        for (x, y, r) in [(180, 210, 120), (850, 180, 100), (150, 820, 110), (880, 840, 130)]:
            d.ellipse([(x - r) * k, (y - r) * k, (x + r) * k, (y + r) * k], fill=GRASS)
        d.ellipse([(512 - 330) * k, (540 - 330) * k, (512 + 330) * k, (540 + 330) * k], fill=GRASS_L)
        d.ellipse([(512 - 330) * k, (540 - 330) * k, (512 + 330) * k, (540 + 330) * k], outline=INK, width=int(22 * k))
    # sparkles
    for (sx, sy, sr) in [(232, 250, 34), (800, 236, 26), (186, 560, 22)]:
        pts = []
        for i in range(8):
            a = i * math.pi / 4
            rr = sr if i % 2 == 0 else sr * 0.36
            pts.append(((sx + math.cos(a) * rr) * k, (sy + math.sin(a) * rr) * k))
        d.polygon(pts, fill=(255, 228, 150, 255), outline=INK)
    # pet (behind, right-bottom)
    px, py, pr = 740, 690, 104
    d.ellipse([(px - pr - 16) * k, (py - pr - 16) * k, (px + pr + 16) * k, (py + pr + 16) * k], fill=INK)
    d.ellipse([(px - pr) * k, (py - pr) * k, (px + pr) * k, (py + pr) * k], fill=(255, 140, 60, 255))
    d.ellipse([(px - pr * 0.62) * k, (py - pr * 0.4) * k, (px + pr * 0.62) * k, (py + pr * 0.7) * k], fill=(255, 200, 115, 255))
    # pet flame crest
    d.polygon([(px * k, (py - pr * 1.65) * k), ((px + 52) * k, (py - pr * 0.6) * k), ((px - 52) * k, (py - pr * 0.6) * k)], fill=(255, 168, 66, 255), outline=INK)
    for ex in (-36, 36):
        d.ellipse([(px + ex - 16) * k, (py - 8 - 16) * k, (px + ex + 16) * k, (py - 8 + 16) * k], fill=INK)
        d.ellipse([(px + ex - 8) * k, (py - 16 - 8) * k, (px + ex + 2) * k, (py - 16 + 2) * k], fill=(255, 255, 255, 255))
    # hero hood
    hx, hy, hr = 500, 470, 238
    d.ellipse([(hx - hr - 22) * k, (hy - hr - 22) * k, (hx + hr + 22) * k, (hy + hr + 22) * k], fill=INK)
    d.ellipse([(hx - hr) * k, (hy - hr) * k, (hx + hr) * k, (hy + hr) * k], fill=(58, 160, 224, 255))
    d.ellipse([(hx - hr * 0.78) * k, (hy - hr * 0.82) * k, (hx - hr * 0.05) * k, (hy - hr * 0.2) * k], fill=(110, 200, 248, 255))
    # face
    fx, fy, fr = 500, 500, 148
    d.ellipse([(fx - fr - 20) * k, (fy - fr - 20) * k, (fx + fr + 20) * k, (fy + fr + 20) * k], fill=INK)
    d.ellipse([(fx - fr) * k, (fy - fr) * k, (fx + fr) * k, (fy + fr) * k], fill=(255, 228, 196, 255))
    # hood rim fold (top of face)
    d.pieslice([(fx - fr - 6) * k, (fy - fr - 40) * k, (fx + fr + 6) * k, (fy + fr - 6) * k], 200, 340, fill=(58, 160, 224, 255))
    # eyes
    for ex in (-58, 58):
        d.ellipse([(fx + ex - 26) * k, (fy + 8 - 30) * k, (fx + ex + 26) * k, (fy + 8 + 30) * k], fill=INK)
        d.ellipse([(fx + ex - 12) * k, (fy + 8 - 22) * k, (fx + ex + 4) * k, (fy + 8 - 6) * k], fill=(255, 255, 255, 255))
    # blush
    for ex in (-98, 98):
        d.ellipse([(fx + ex - 26) * k, (fy + 58) * k, (fx + ex + 26) * k, (fy + 86) * k], fill=(255, 160, 160, 130))
    # smile
    d.arc([(fx - 42) * k, (fy + 30) * k, (fx + 42) * k, (fy + 96) * k], 20, 160, fill=INK, width=int(14 * k))
    # scarf
    d.arc([(hx - 190) * k, (hy + 150) * k, (hx + 190) * k, (hy + 330) * k], 200, 340, fill=INK, width=int(54 * k))
    d.arc([(hx - 190) * k, (hy + 150) * k, (hx + 190) * k, (hy + 330) * k], 200, 340, fill=(250, 210, 100, 255), width=int(34 * k))
    return img


def main():
    icon = draw_icon(1024, False)
    icon.convert("RGB").save("assets/icon/icon_512.png")
    icon.resize((192, 192), Image.LANCZOS).save("assets/icon/icon_192.png")
    fg = draw_icon(432, True)
    # adaptive foreground: keep content inside the safe zone
    safe = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
    inner = fg.resize((int(432 * 0.8), int(432 * 0.8)), Image.LANCZOS)
    safe.alpha_composite(inner, ((432 - inner.width) // 2, (432 - inner.height) // 2))
    safe.save("assets/icon/adaptive_fg_432.png")
    Image.new("RGBA", (432, 432), BG).save("assets/icon/adaptive_bg_432.png")
    mono = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
    md = ImageDraw.Draw(mono)
    md.ellipse([432 * 0.26, 432 * 0.26, 432 * 0.74, 432 * 0.74], fill=(255, 255, 255, 255))
    md.ellipse([432 * 0.38, 432 * 0.4, 432 * 0.62, 432 * 0.66], fill=(0, 0, 0, 0))
    mono.save("assets/icon/adaptive_mono_432.png")
    print("icons written to assets/icon/")


if __name__ == "__main__":
    main()
