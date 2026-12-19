# صور صفحة جوجل بلاي: الأيقونة 512×512 وصورة العرض 1024×500، من صورة الأيقونة وخط Amiri.
# التشغيل من جذر المستودع: python3 tool/store_art.py  (بيكتب في store/)
import math, pathlib
from PIL import Image, ImageDraw, ImageFont, ImageFilter
ROOT=pathlib.Path(__file__).resolve().parent.parent
F=str(ROOT/'assets/fonts')+'/'
OUT=ROOT/'store'
SRC=ROOT/'tool/icon_source.png'
# أيقونة المتجر: مربع كامل (جوجل بلاي بيقص الأركان بنفسه)، والأركان بلون خلفية الأيقونة المتغيرة
icon=Image.new('RGBA',(1024,1024),(15,61,38,255))
icon.alpha_composite(Image.open(SRC).convert('RGBA'))
icon.resize((512,512),Image.LANCZOS).save(OUT/'icon-512.png')
W,H=1024,500
S=2
im=Image.new('RGB',(W*S,H*S))
d=ImageDraw.Draw(im)
# radial-ish gradient dark green
g=Image.new('L',(W*S,H*S))
gd=ImageDraw.Draw(g)
cx,cy=W*S*0.7,H*S*0.5
for r in range(int(W*S*0.9),0,-8):
    v=int(255*max(0,1-r/(W*S*0.9)))
    gd.ellipse([cx-r,cy-r,cx+r,cy+r],fill=v)
dark=Image.new('RGB',im.size,(6,32,20)); light=Image.new('RGB',im.size,(22,84,52))
im=Image.composite(light,dark,g)
d=ImageDraw.Draw(im,'RGBA')
# faint 8-point star pattern
def star8(x,y,R,col,w):
    pts=[]
    for i in range(16):
        a=math.radians(i*22.5); rr=R if i%2==0 else R*0.72
        pts.append((x+rr*math.cos(a),y+rr*math.sin(a)))
    d.polygon(pts,outline=col,width=w)
step=110*S
for j in range(-1,7):
    for i in range(-1,12):
        x=i*step+(step/2 if j%2 else 0); y=j*step*0.87
        star8(x,y,34*S,(214,175,62,22),2*S)
# gold lines
d.line([(0,6*S),(W*S,6*S)],fill=(214,175,62,200),width=3*S)
d.line([(0,(H-6)*S),(W*S,(H-6)*S)],fill=(214,175,62,200),width=3*S)
# icon on right side
ic=Image.open(SRC).convert('RGBA')
sz=340*S
ic=ic.resize((sz,sz),Image.LANCZOS)
sh=Image.new('RGBA',(sz+80*S,sz+80*S),(0,0,0,0))
a=ic.split()[3].point(lambda v:int(v*0.55))
sh.paste((0,0,0,255),(40*S,52*S),a)
sh=sh.filter(ImageFilter.GaussianBlur(18*S))
ix,iy=(W-70-340)*S,80*S
im.paste(sh,(ix-40*S,iy-40*S),sh)
im.paste(ic,(ix,iy),ic)
# text on left (RTL reading order right-aligned against icon)
title=ImageFont.truetype(F+'Amiri-Bold.ttf',118*S)
sub=ImageFont.truetype(F+'Amiri-Regular.ttf',33*S)
tx=(W-70-340-50)*S
def rtext(y,txt,font,fill,shadow=True):
    bb=d.textbbox((0,0),txt,font=font,direction='rtl',language='ar')
    w=bb[2]-bb[0]
    x=(70*S+tx)/2-w/2-bb[0]
    if shadow: d.text((x+3*S,y+4*S),txt,font=font,fill=(0,0,0,140),direction='rtl',language='ar')
    d.text((x,y),txt,font=font,fill=fill,direction='rtl',language='ar')
    return w
w=rtext(55*S,'كاشف الدرر',title,(236,202,98))
d.line([((70*S+tx)/2-w/2,265*S),((70*S+tx)/2+w/2,265*S)],fill=(214,175,62,160),width=2*S)
rtext(285*S,'القرآن الكريم • مواقيت الصلاة والأذان • القبلة',sub,(250,244,226))
rtext(345*S,'الأذكار • السبحة • الحاسبة الشرعية • الإذاعة',sub,(250,244,226))
im.resize((W,H),Image.LANCZOS).save(OUT/'feature-1024x500.png')
