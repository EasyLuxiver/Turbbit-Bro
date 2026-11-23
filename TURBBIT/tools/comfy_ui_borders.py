# -*- coding: utf-8 -*-
"""Four 9-slice border candidates for producer QC (not integrated)."""
from __future__ import annotations
import json, subprocess, sys
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
TEMPLATE=ROOT/"docs/reports/ai_art_completion/workflow_whale_tail.json"
OUT=ROOT/"art_source/ui/generated/borders"; WF=OUT/"workflows"
TOOL=ROOT/"tools/comfy_generate.py"; PY=sys.executable
STYLE=("hand-painted cartoon game UI border, thick rough dark brown ink outline, "
       "flat cel colours, isolated on pure white background, no text, no letters, "
       "no icons, no character, no scenery, no watermark, straight-on view")
NEG=("text, letters, numbers, logo, watermark, signature, character, scenery, "
     "3d render, photograph, glossy plastic, blurry, thin faint outline, "
     "cropped, cut off, multiple frames")
ITEMS=[
 ("v1_thin_ink", 882101,
  "thin rough hand-inked rectangular border, slightly uneven line, no wood, "
  "hollow empty center, " + STYLE),
 ("v2_thick_ink", 882102,
  "thick rough hand-inked double-line rectangular border, uneven brush edges, "
  "no wood, no metal, hollow empty center, " + STYLE),
 ("v3_paper_deckle", 882103,
  "cream paper cutout frame with wavy deckled edges, plain corners, "
  "hollow empty center, no wood, no metal, " + STYLE),
 ("v4_brush_soft", 882104,
  "soft rounded hand-painted ink outline border, broken brush edge, "
  "plain cream margin, hollow empty center, no decorations, " + STYLE),
]
def main():
    OUT.mkdir(parents=True,exist_ok=True); WF.mkdir(parents=True,exist_ok=True)
    only=sys.argv[1:] or [i[0] for i in ITEMS]
    for name,seed,prompt in ITEMS:
        if name not in only: continue
        wf=json.loads(TEMPLATE.read_text(encoding='utf-8'))
        wf["6"]["inputs"]["text"]=prompt; wf["7"]["inputs"]["text"]=NEG
        wf["9"]["inputs"]["seed"]=seed; wf["9"]["inputs"]["steps"]=28
        wf["11"]["inputs"]["filename_prefix"]="pipeline/tbb_"+name
        wfp=WF/("workflow_%s.json"%name)
        wfp.write_text(json.dumps(wf,ensure_ascii=False,indent=2),encoding='utf-8')
        out=OUT/(name+".png"); print("GENERATE",name,flush=True)
        subprocess.call([PY,str(TOOL),str(wfp),str(out),"--wait","1200"])
    return 0
if __name__=="__main__": raise SystemExit(main())
