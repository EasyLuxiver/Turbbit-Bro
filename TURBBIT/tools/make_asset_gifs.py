import os
from PIL import Image
BASE = r'd:\GAMESTUDIO\TURBBIT\screenshots'

def build(folder, prefix, crop, out, scale=2, duration=90):
    d = os.path.join(BASE, folder)
    frames = sorted(f for f in os.listdir(d) if f.startswith(prefix) and f.endswith('.png'))
    imgs = []
    for f in frames:
        im = Image.open(os.path.join(d, f)).convert('RGB').crop(crop)
        im = im.resize((im.width * scale, im.height * scale), Image.LANCZOS)
        imgs.append(im)
    if not imgs:
        raise SystemExit('no frames in ' + d)
    path = os.path.join(BASE, out)
    imgs[0].save(path, save_all=True, append_images=imgs[1:], duration=duration,
                 loop=0, optimize=True)
    print(out, len(imgs), imgs[0].size, os.path.getsize(path))

# puffer: 1280x720, puffer bottom around screen (lead+340, 352)
build('gif_puffer', 'puffer_', (760, 230, 1040, 420), 'puffer-ingame.gif', 2)
# octopus wall: screen x 590..719, y 330..580
build('gif_octopus', 'octo_', (520, 290, 790, 600), 'octopus-ingame.gif', 2)
