# אייקון: נר נשמה לבן על אבן כהה. הרצה: python -I tests/icon.py
from PIL import Image, ImageDraw, ImageFilter
S = 2048
img = Image.new('RGB', (S, S), (30, 33, 41))
glow = Image.new('L', (S, S), 0)
ImageDraw.Draw(glow).ellipse((424, 110, 1624, 1310), fill=150)
glow = glow.filter(ImageFilter.GaussianBlur(210))
img.paste(Image.new('RGB', (S, S), (232, 150, 50)), (0, 0), glow)
d = ImageDraw.Draw(img)
def flame(cx, top, bottom, w, color):
    h = bottom - top
    def bez(p0, p1, p2, p3):
        return [tuple((1-t)**3*p0[i] + 3*(1-t)**2*t*p1[i] + 3*(1-t)*t*t*p2[i] + t**3*p3[i] for i in (0, 1)) for t in [k/60 for k in range(61)]]
    a = bez((cx, top), (cx + w*.2, top + h*.35), (cx + w*.85, bottom), (cx, bottom))
    b = bez((cx, bottom), (cx - w*.85, bottom), (cx - w*.2, top + h*.35), (cx, top))
    d.polygon(a + b, fill=color)
d.rounded_rectangle((724, 1170, 1324, 1760), radius=80, fill=(244, 240, 231))
d.ellipse((724, 1130, 1324, 1240), fill=(255, 253, 247))
d.rectangle((1006, 1040, 1042, 1185), fill=(70, 68, 66))
flame(1024, 340, 1070, 380, (246, 160, 46))
flame(1024, 620, 1040, 210, (255, 222, 120))
flame(1024, 830, 1020, 100, (255, 250, 225))
img.resize((1024, 1024), Image.LANCZOS).save('Assets.xcassets/AppIcon.appiconset/icon.png')
