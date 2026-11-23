import sys, os
from PIL import Image
src = r'd:\GAMESTUDIO\TURBBIT\screenshots\idle_frames'
dst = r'd:\GAMESTUDIO\TURBBIT\screenshots\idle-preview.gif'
frames = sorted(f for f in os.listdir(src) if f.endswith('.png'))
imgs = []
for f in frames:
    im = Image.open(os.path.join(src, f)).convert('RGB')
    im.thumbnail((640, 360), Image.LANCZOS)
    imgs.append(im)
if not imgs:
    raise SystemExit('no frames')
imgs[0].save(dst, save_all=True, append_images=imgs[1:], duration=int(1000/24), loop=0, optimize=True)
print('gif', dst, len(imgs), 'frames', os.path.getsize(dst))
