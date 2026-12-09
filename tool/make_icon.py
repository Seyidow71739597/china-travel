"""China Travel ikonu: gradyan zemin, beyaz uçak, kesikli rota."""
import math, sys
from PIL import Image, ImageDraw, ImageFilter

out = sys.argv[1]
S = 4096  # çizim boyutu (sonra 1024'e küçültülür: yumuşak kenar)

def plane_layer(size):
    """Yukarı bakan uçak, 1000 birimlik kutuda; döndürülmüş katman döner."""
    k = size / 1000
    im = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    W = (255, 255, 255, 255)
    P = lambda pts: [(x * k, y * k) for x, y in pts]
    d.rounded_rectangle((462 * k, 150 * k, 538 * k, 830 * k), radius=38 * k, fill=W)  # gövde
    for sgn in (1, -1):
        m = lambda pts: [(500 + sgn * (x - 500), y) for x, y in pts]
        d.polygon(P(m([(530, 400), (880, 590), (880, 645), (530, 560)])), fill=W)  # kanat
        d.polygon(P(m([(530, 715), (690, 790), (690, 828), (530, 795)])), fill=W)  # kuyruk
    return im.rotate(-45, resample=Image.BICUBIC)

def content(size, scale):
    """Uçak + kesikli iz; [scale] içerik ölçeği (adaptive ikon güvenli alanı için küçük)."""
    im = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = size / 2
    f = lambda x, y: (c + (x - 512) * scale * size / 1024, c + (y - 512) * scale * size / 1024)
    # kesikli rota: başlangıç noktası sol altta, uçağın kuyruğuna kıvrılır
    p0, p1, p2 = (205, 845), (215, 620), (420, 625)
    pts = []
    for i in range(0, 201):
        t = i / 200
        x = (1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t * t * p2[0]
        y = (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t * t * p2[1]
        pts.append(f(x, y))
    lw = int(26 * scale * size / 1024)
    seg, on = 0, True
    acc = 0.0
    dash = 46 * scale * size / 1024
    gap = 34 * scale * size / 1024
    cur = [pts[0]]
    for a, b in zip(pts, pts[1:]):
        acc += math.dist(a, b)
        cur.append(b)
        if acc >= (dash if on else gap):
            if on:
                dash_layer = Image.new('RGBA', im.size, (0, 0, 0, 0))
                dd = ImageDraw.Draw(dash_layer)
                dd.line([cur[0], cur[len(cur) // 2], cur[-1]], fill=(255, 255, 255, 255), width=lw, joint='curve')
                for (ex, ey) in (cur[0], cur[-1]):
                    dd.ellipse((ex - lw / 2, ey - lw / 2, ex + lw / 2, ey + lw / 2), fill=(255, 255, 255, 255))
                dash_layer.putalpha(dash_layer.getchannel('A').point(lambda v: v * 0.6))
                im.alpha_composite(dash_layer)
            on, acc, cur = not on, 0.0, [b]
    r = 34 * scale * size / 1024
    x, y = f(*p0)
    d.ellipse((x - r * 1.7, y - r * 1.7, x + r * 1.7, y + r * 1.7), fill=(96, 165, 250, 90))
    d.ellipse((x - r, y - r, x + r, y + r), fill=(96, 165, 250, 255))
    # uçak
    ps = int(600 * scale * size / 1024)
    pl = plane_layer(ps)
    cx, cy = f(575, 455)
    shadow = Image.new('RGBA', pl.size, (0, 0, 0, 0))
    shadow.putalpha(pl.getchannel('A').point(lambda a: a * 0.35))
    shadow = shadow.filter(ImageFilter.GaussianBlur(ps / 60))
    off = int(ps / 45)
    im.alpha_composite(shadow, (int(cx - ps / 2) + off, int(cy - ps / 2) + off * 2))
    im.alpha_composite(pl, (int(cx - ps / 2), int(cy - ps / 2)))
    return im

def gradient(size):
    """Sol üst mavi (#2563EB) → sağ alt lacivert (#0B1533)."""
    a, b = (37, 99, 235), (11, 21, 51)
    g = Image.new('RGB', (256, 256))
    px = g.load()
    for y in range(256):
        for x in range(256):
            t = min(1, (x + y) / 510 * 1.15)
            t = t ** 0.9
            px[x, y] = tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))
    return g.resize((size, size), Image.BICUBIC).convert('RGBA')

bg = gradient(S)
full = bg.copy()
full.alpha_composite(content(S, 1.0))
full.resize((1024, 1024), Image.LANCZOS).save(f'{out}/app_icon.png')
bg.resize((1024, 1024), Image.LANCZOS).save(f'{out}/background.png')
content(S, 0.62).resize((1024, 1024), Image.LANCZOS).save(f'{out}/foreground.png')
# önizleme: yuvarlatılmış köşe
prev = full.resize((512, 512), Image.LANCZOS)
mask = Image.new('L', (512, 512), 0)
ImageDraw.Draw(mask).rounded_rectangle((0, 0, 511, 511), radius=110, fill=255)
p = Image.new('RGBA', (512, 512), (255, 255, 255, 255))
p.paste(prev, (0, 0), mask)
p.save(sys.argv[2])
