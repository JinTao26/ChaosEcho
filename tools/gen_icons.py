"""生成 Android 启动图标（导出前运行一次：python3 tools/gen_icons.py）"""
from PIL import Image, ImageDraw


def base(size, transparent_bg):
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0) if transparent_bg else (14, 20, 28, 255))
    d = ImageDraw.Draw(img)
    cx = cy = size / 2
    if not transparent_bg:
        for r, a in [(size * 0.46, 40), (size * 0.38, 55)]:
            d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=(60, 150, 220, a), width=max(2, int(size * 0.012)))
    r = size * 0.20
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(64, 170, 224, 255))
    d.ellipse([cx - r * 0.55, cy - r * 0.55, cx + r * 0.1, cy + r * 0.1], fill=(140, 224, 255, 255))
    d.line([cx, cy, cx + size * 0.30, cy - size * 0.10], fill=(255, 220, 140, 255), width=int(size * 0.07))
    d.ellipse([cx + size * 0.27, cy - size * 0.13, cx + size * 0.33, cy - size * 0.07], fill=(250, 200, 110, 255))
    pr = size * 0.10
    px, py = size * 0.22, size * 0.75
    d.ellipse([px - pr, py - pr, px + pr, py + pr], fill=(255, 110, 45, 255))
    d.ellipse([px - pr * 0.5, py - pr * 0.6, px + pr * 0.3, py + pr * 0.2], fill=(255, 185, 80, 255))
    return img


base(1024, False).convert("RGB").save("assets/icon/icon_512.png")
base(192, False).resize((192, 192), Image.LANCZOS).save("assets/icon/icon_192.png")
base(432, True).save("assets/icon/adaptive_fg_432.png")
Image.new("RGBA", (432, 432), (14, 20, 28, 255)).save("assets/icon/adaptive_bg_432.png")
mono = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
ImageDraw.Draw(mono).ellipse([432 * 0.3, 432 * 0.3, 432 * 0.7, 432 * 0.7], fill=(255, 255, 255, 255))
mono.save("assets/icon/adaptive_mono_432.png")
print("icons written to assets/icon/")
