# بيعمل أحجام أيقونة التطبيق من صورة صاحب التطبيق. التشغيل:
# python3 tool/make_icon.py <الصورة> tool/icon_source.png tool/android_res 15,61,38
# الأركان السودا بره الإطار الدهبي بتبقى شفافة، والصورة بتملأ الجزء الظاهر (72 من 108) في الأيقونة المتغيرة.
import sys
from PIL import Image, ImageDraw, ImageFilter
src, out_src, res, bg = sys.argv[1], sys.argv[2], sys.argv[3], tuple(int(x) for x in sys.argv[4].split(','))
im = Image.open(src).convert('RGB')
W = im.size[0]
# black corners outside the rounded gold frame -> transparent
mask = Image.new('L', im.size, 255)
dark = im.convert('L').point(lambda v: 255 if v < 40 else 0)
fill = dark.copy()
for c in [(0, 0), (W-1, 0), (0, W-1), (W-1, W-1)]:
    ImageDraw.floodfill(fill, c, 128)
alpha = fill.point(lambda v: 0 if v == 128 else 255).filter(ImageFilter.GaussianBlur(1.2))
rgba = im.convert('RGBA'); rgba.putalpha(alpha)
rgba.resize((1024, 1024), Image.LANCZOS).save(out_src)
dens = {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}
for d, k in dens.items():
    # legacy icon: the whole artwork with its own rounded frame
    n = int(48 * k)
    rgba.resize((n, n), Image.LANCZOS).save(f'{res}/mipmap-{d}/ic_launcher.png')
    # adaptive foreground: artwork fills the 72dp visible area of the 108dp layer
    L = int(108 * k); a = int(round(72 * k)); o = (L - a) // 2
    fg = Image.new('RGBA', (L, L), (0, 0, 0, 0))
    fg.paste(rgba.resize((a, a), Image.LANCZOS), (o, o), rgba.resize((a, a), Image.LANCZOS))
    fg.save(f'{res}/drawable-{d}/ic_launcher_foreground.png')
Image.new('RGB', (432, 432), bg).save(f'{res}/drawable-nodpi/ic_launcher_background.png')
