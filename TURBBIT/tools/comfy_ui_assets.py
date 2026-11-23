# -*- coding: utf-8 -*-
"""ComfyUI UI assets: 9-slice panel frame + empty progress-bar frame."""
from __future__ import annotations
import json, subprocess, sys, time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TEMPLATE = ROOT / "docs/reports/ai_art_completion/workflow_whale_tail.json"
OUT = ROOT / "art_source/ui/generated"
WF = OUT / "workflows"
TOOL = ROOT / "tools/comfy_generate.py"
PY = sys.executable
STYLE = ("hand-painted cartoon game UI asset, thick rough dark brown ink outline, "
         "flat cel colours, cream paper, isolated on pure white background, "
         "no text, no letters, no icons, no character, no scenery, no watermark")
NEG = ("text, letters, numbers, logo, watermark, signature, character, scenery, "
       "3d render, photograph, glossy plastic, blurry, thin faint outline, "
       "cropped, cut off, multiple objects")

ITEMS = [
    ("ui_panel_frame", 881101, 1024, 1024,
     "empty rectangular game UI panel, four corners with small wooden studs, "
     "thick uneven dark brown ink border all around, clean empty cream paper "
     "center, slight paper texture, " + STYLE),
    ("ui_bar_empty", 881102, 1024, 512,
     "empty horizontal game UI progress bar frame, long rounded rectangle, "
     "thick uneven dark brown ink border, hollow clean transparent interior, "
     "no fill, no segments, no text, " + STYLE),
]

def main() -> int:
    OUT.mkdir(parents=True, exist_ok=True); WF.mkdir(parents=True, exist_ok=True)
    only = sys.argv[1:] or [i[0] for i in ITEMS]
    for name, seed, w, h, prompt in ITEMS:
        if name not in only: continue
        wf = json.loads(TEMPLATE.read_text(encoding="utf-8"))
        wf["6"]["inputs"]["text"] = prompt
        wf["7"]["inputs"]["text"] = NEG
        wf["8"]["inputs"]["width"] = w
        wf["8"]["inputs"]["height"] = h
        wf["9"]["inputs"]["seed"] = seed
        wf["9"]["inputs"]["steps"] = 28
        wf["11"]["inputs"]["filename_prefix"] = "pipeline/tbb_" + name
        wf_path = WF / ("workflow_%s.json" % name)
        wf_path.write_text(json.dumps(wf, ensure_ascii=False, indent=2), encoding="utf-8")
        out = OUT / ("%s.png" % name)
        print("GENERATE", name, "->", out, flush=True)
        rc = subprocess.call([PY, str(TOOL), str(wf_path), str(out), "--wait", "1200"])
        print("DONE", name, rc, flush=True)
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
