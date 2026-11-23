import os
from PIL import Image

BASE = r'd:\GAMESTUDIO\TURBBIT'
OUT = os.path.join(BASE, 'screenshots')
BG = (216, 222, 226, 255)  # neutral light gray

# --- octopus: the 16 frames of the runtime strip ---
strip = Image.open(os.path.join(BASE, 'assets/art/octopus_strip.png')).convert('RGBA')
W, H = 258, 500
frames = []
for i in range(16):
    f = Image.new('RGBA', (W, H), BG)
    f.alpha_composite(strip.crop((i * W, 0, (i + 1) * W, H)))
    frames.append(f.convert('RGB'))
path = os.path.join(OUT, 'octopus-asset.gif')
frames[0].save(path, save_all=True, append_images=frames[1:], duration=90, loop=0, optimize=True)
print('octopus', path, len(frames), os.path.getsize(path))

# --- puffer: the 4 runtime frames used in game ---
pframes = []
for i in range(1, 5):
    im = Image.open(os.path.join(BASE, f'assets/art/puffer_anim_0{i}_runtime.png')).convert('RGBA')
    f = Image.new('RGBA', im.size, BG)
    f.alpha_composite(im)
    pframes.append(f.convert('RGB'))
# hold the biggest frame a bit like the game does
seq = [0, 1, 2, 3, 3, 3]
path = os.path.join(OUT, 'puffer-asset.gif')
pframes[0].save(path, save_all=True, append_images=[pframes[i] for i in seq[1:]],
                duration=120, loop=0, optimize=True)
print('puffer', path, len(seq), os.path.getsize(path))
