from pathlib import Path
from PIL import Image
root = Path(__file__).resolve().parents[1]
source = Image.open(root / 'assets/brand/errandly-mascot.png').convert('RGBA')
source = source.crop(source.getbbox())
res = root / 'android/app/src/main/res'
for density, size in [('mdpi',48),('hdpi',72),('xhdpi',96),('xxhdpi',144),('xxxhdpi',192)]:
    canvas = Image.new('RGBA',(size,size),'#F6F8F2')
    mark = source.copy(); mark.thumbnail((round(size*.76),round(size*.76)),Image.Resampling.LANCZOS)
    canvas.alpha_composite(mark,((size-mark.width)//2,(size-mark.height)//2))
    canvas.convert('RGB').save(res / f'mipmap-{density}/ic_launcher.png')
foreground = Image.new('RGBA',(432,432))
mark = source.copy(); mark.thumbnail((240,240),Image.Resampling.LANCZOS)
foreground.alpha_composite(mark,((432-mark.width)//2,(432-mark.height)//2))
(res/'drawable-nodpi').mkdir(exist_ok=True)
foreground.save(res/'drawable-nodpi/ic_launcher_foreground.png')
