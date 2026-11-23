# -*- coding: utf-8 -*-
"""Cut the generated border candidates to hollow borders and build a QC sheet."""
from __future__ import annotations
from collections import deque
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import numpy as np

ROOT=Path(__file__).resolve().parents[1]
SRC=ROOT/"art_source/ui/generated/borders"
OUT=ROOT/"docs/reports/ai_art_completion/BORDER-CANDIDATES-2026-11-22.png"
FONTS=[r"C:\Windows\Fonts\msyh.ttc",r"C:\Windows\Fonts\simhei.ttf"]

def font(s):
    for p in FONTS:
        if Path(p).exists():
            try: return ImageFont.truetype(p,s)
            except OSError: pass
    return ImageFont.load_default()

def hollow(path: Path) -> Image.Image | None:
    if not path.exists(): return None
    im=Image.open(path).convert("RGBA"); a=np.array(im); h,w=a.shape[:2]
    bright=(a[:,:,0].astype(np.int16)+a[:,:,1]+a[:,:,2])/3.0
    mask=np.zeros((h,w),dtype=bool)
    q=deque()
    seeds=[(y,x) for x in range(w) for y in (0,h-1)]+[(y,x) for y in range(h) for x in (0,w-1)]
    seeds += [(h//2,w//2),(h//2,w//4),(h//2,3*w//4),(h//4,w//2),(3*h//4,w//2)]
    for y,x in seeds:
        if bright[y,x]>205 and not mask[y,x]:
            mask[y,x]=True; q.append((y,x))
    while q:
        y,x=q.popleft()
        for dy,dx in ((1,0),(-1,0),(0,1),(0,-1)):
            ny,nx=y+dy,x+dx
            if 0<=ny<h and 0<=nx<w and not mask[ny,nx] and bright[ny,nx]>205:
                mask[ny,nx]=True; q.append((ny,nx))
    a[mask,3]=0
    out=Image.fromarray(a)
    bbox=out.split()[3].getbbox()
    return out.crop(bbox) if bbox else out

def main():
    items=[("V1","细墨线 / thin ink","v1_thin_ink.png"),
           ("V2","粗双线墨框 / thick ink","v2_thick_ink.png"),
           ("V3","纸边毛边 / deckled paper","v3_paper_deckle.png"),
           ("V4","软笔圆角 / soft brush","v4_brush_soft.png")]
    cell=430; margin=30; header=120; footer=70; cols=2
    W=margin*2+cols*cell; H=header+2*cell+footer
    sheet=Image.new("RGB",(W,H),(238,231,216)); d=ImageDraw.Draw(sheet)
    ink=(52,44,36); muted=(96,86,74)
    d.text((margin,24),"TURBBIT · 边框候选（无木角） / BORDER CANDIDATES",font=font(28),fill=ink)
    d.text((margin,68),"只保留边框本身，内部/外部透明；选定后我再做九宫格并接回 UI。",font=font(18),fill=muted)
    for i,(code,label,fname) in enumerate(items):
        x0=margin+(i%cols)*cell; y0=header+(i//cols)*cell
        d.rounded_rectangle((x0+8,y0+8,x0+cell-8,y0+cell-8),radius=10,
                            fill=(252,248,240),outline=(198,182,158),width=2)
        im=hollow(SRC/fname)
        if im is not None:
            im.thumbnail((cell-70,cell-90),Image.Resampling.LANCZOS)
            sheet.paste(im,(x0+(cell-im.width)//2,y0+20+(cell-90-im.height)//2),im)
        d.text((x0+18,y0+cell-58),f"{code}  {label}",font=font(19),fill=ink)
        d.text((x0+18,y0+cell-30),fname,font=font(13),fill=muted)
    d.text((margin,H-48),"V1–V4 全部无木角；如还要更细/更粗/更旧，我再按这个方向加。",font=font(16),fill=muted)
    OUT.parent.mkdir(parents=True,exist_ok=True); sheet.save(OUT)
    print("SHEET",OUT,sheet.size)
    return 0
if __name__=="__main__": raise SystemExit(main())
