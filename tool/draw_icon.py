# الأيقونة القديمة (مصحف مفتوح وهلال) مرسومة بالكود. اتبدلت بصورة صاحب التطبيق (tool/make_icon.py). التشغيل: python3 tool/draw_icon.py /tmp/out
# وبعدين الأحجام بتتعمل في tool/android_res (mipmap-* و drawable-*).
import math, sys
from PIL import Image, ImageDraw, ImageFilter

S = 1024 * 4  # supersample
GOLD = (214, 175, 62)
GOLD_D = (168, 128, 30)
CREAM = (255, 249, 232)
CREAM_D = (238, 226, 196)

def bez(p0, p1, p2, n=60):
    return [((1-t)**2*p0[0]+2*(1-t)*t*p1[0]+t*t*p2[0], (1-t)**2*p0[1]+2*(1-t)*t*p1[1]+t*t*p2[1]) for t in [i/n for i in range(n+1)]]

def sc(pts, k=S/1024): return [(x*k, y*k) for x, y in pts]

def foreground(size_units=1024, scale=1.0, dy=0):
    """mushaf + crescent on transparent, drawn in a 1024 box, content scaled around center"""
    im = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    def T(pts):
        return sc([(512 + (x-512)*scale, 512 + (y-512)*scale + dy) for x, y in pts])
    # crescent
    cx, cy, r = 512, 330, 150
    moon = Image.new('L', (S, S), 0)
    md = ImageDraw.Draw(moon)
    def circ(c, rr): 
        (x, y), = T([c]); k = S/1024*scale; return [x-rr*k, y-rr*k, x+rr*k, y+rr*k]
    md.ellipse(circ((cx, cy), r), fill=255)
    md.ellipse(circ((cx+62, cy-40), r*0.86), fill=0)
    im.paste(Image.new('RGBA', (S, S), GOLD+(255,)), (0, 0), moon)
    # small star in crescent's opening
    sx, sy, R = 600, 330, 34
    star = [(sx + (R if i%2==0 else R*0.42)*math.cos(math.radians(-90+i*36)), sy + (R if i%2==0 else R*0.42)*math.sin(math.radians(-90+i*36))) for i in range(10)]
    d.polygon(T(star), fill=GOLD)
    # open mushaf
    spine_top, spine_bot = (512, 560), (512, 800)
    def page(sign, fill, edge):
        outer_top = (512 + sign*300, 520)
        outer_bot = (512 + sign*300, 760)
        top = bez(spine_top, (512 + sign*150, 500), outer_top)
        bot = bez(outer_bot, (512 + sign*150, 740), spine_bot)
        pts = top + [outer_bot] + bot
        d.polygon(T(pts), fill=fill)
        d.line(T(top), fill=edge, width=int(10*S/1024*scale))
        d.line(T([outer_top, outer_bot]), fill=edge, width=int(10*S/1024*scale))
        d.line(T(bot), fill=edge, width=int(10*S/1024*scale))
        # text lines
        for i in range(4):
            y0 = 575 + i*42
            ln = bez((512 + sign*40, y0+12), (512 + sign*150, y0-6), (512 + sign*255, y0))
            d.line(T(ln), fill=GOLD_D+(170,), width=int(7*S/1024*scale))
    # cover under pages
    cover = bez((512, 820), (512 - 170, 790), (512 - 325, 790)) + [(512-325, 540), (512+325, 540)] + bez((512+325, 790), (512+170, 790), (512, 820))
    d.polygon(T(cover), fill=GOLD_D)
    page(-1, CREAM, GOLD)
    page(1, CREAM_D, GOLD)
    d.line(T([spine_top, spine_bot]), fill=GOLD_D, width=int(8*S/1024*scale))
    return im

def background():
    im = Image.new('RGBA', (S, S))
    top, bot = (27, 94, 59), (11, 45, 28)
    px = Image.linear_gradient('L').resize((S, S))
    g = Image.composite(Image.new('RGBA', (S, S), bot+(255,)), Image.new('RGBA', (S, S), top+(255,)), px)
    # soft glow behind
    glow = Image.new('L', (S, S), 0)
    ImageDraw.Draw(glow).ellipse([S*0.18, S*0.12, S*0.82, S*0.78], fill=70)
    glow = glow.filter(ImageFilter.GaussianBlur(S/12))
    g.paste(Image.new('RGBA', (S, S), (214, 175, 62, 255)), (0, 0), glow.point(lambda v: v//3))
    return g

out = sys.argv[1]
bg = background()
fg_full = foreground(scale=1.0, dy=-40)
full = bg.copy(); full.alpha_composite(fg_full)
full.resize((1024, 1024), Image.LANCZOS).save(f'{out}/icon_full.png')
# adaptive foreground: content must sit in the inner 66/108 safe zone -> scale ~0.62
fg_ad = foreground(scale=0.72, dy=-28)
fg_ad.resize((1024, 1024), Image.LANCZOS).save(f'{out}/fg.png')
bg.resize((1024, 1024), Image.LANCZOS).save(f'{out}/bg.png')
