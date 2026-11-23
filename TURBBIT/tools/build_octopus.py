"""Bake the producer's 3 octopus-tentacle frames into runtime 96x250 art (2x)
and a ping-pong GIF preview.
"""
import os
from PIL import Image

SRC = r'd:\GAMESTUDIO\TURBBIT\art_source\octopus\章鱼障碍物'
OUT = r'd:\GAMESTUDIO\TURBBIT\assets\art'
GIF = r'd:\GAMESTUDIO\TURBBIT\screenshots\octopus-preview.gif'
NAMES = ['obst_octopus_tentacle.png', 'obst_octopus_tentacle2.png',
         'obst_octopus_tentacle3.png']
# fixed crop so the top sway is visible and the bottom stays aligned
BOX = (437, 150, 1081, 1399)
W, H = 96 * 2, 250 * 2

frames = []
for i, name in enumerate(NAMES, 1):
    im = Image.open(os.path.join(SRC, name)).convert('RGBA')
    im = im.crop(BOX).resize((W, H), Image.LANCZOS)
    im.save(os.path.join(OUT, f'octopus_frames_{i}.png'))
    frames.append(im.resize((W // 2, H // 2), Image.LANCZOS))
    print('baked', i)

seq = [0, 1, 2, 1]
gif_frames = [frames[i] for i in seq * 3]  # 3 loops of the ping-pong
gif_frames[0].save(GIF, save_all=True, append_images=gif_frames[1:],
                   duration=110, loop=0, optimize=True)
print('gif', GIF, len(gif_frames), os.path.getsize(GIF))
