# -*- coding: utf-8 -*-
"""Generate the obstacle replacement base art (seagull / shark / tentacle / claw).

Uses the same Anima + outline LoRA workflow that produced whale_tail.png.
Outputs 1024x1024 PNGs into art_source/scene/generated/obstacle_*.png.
"""
from __future__ import annotations

import json
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TEMPLATE = ROOT / "docs/reports/ai_art_completion/workflow_whale_tail.json"
OUT_DIR = ROOT / "art_source/scene/generated"
WF_DIR = OUT_DIR / "workflows"
TOOL = ROOT / "tools/comfy_generate.py"
PY = sys.executable

NEG = ("text, letters, numbers, logo, watermark, signature, multiple creatures, "
       "background scenery, gradient, glossy plastic, 3d render, photograph, "
       "blurry, soft airbrush, thin faint outline, cropped, cut off, extra limbs")

ITEMS = [
    ("seagull", 771101,
     "cartoon seagull side view, wings spread in a low dive, white and gray "
     "feathers, orange beak and feet, angry determined eye, hand-painted cartoon "
     "game asset, thick rough dark brown ink outline, flat cel colours, isolated "
     "on pure white background with generous margin, clean closed cutout, "
     "no text, no labels, no scenery, no character"),
    ("shark", 771102,
     "cartoon tiger shark side view, mouth open showing blunt teeth, dark slate "
     "blue-gray back and cream belly, menacing but comedic, hand-painted cartoon "
     "game asset, thick rough dark brown ink outline, flat cel colours, isolated "
     "on pure white background with generous margin, clean closed cutout, "
     "no text, no labels, no scenery, no character"),
    ("octopus_tentacle", 771103,
     "giant purple octopus tentacle rising from the sea, one thick curled arm "
     "covered with pale suckers, side view, hand-painted cartoon game asset, "
     "thick rough dark brown ink outline, flat cel colours, isolated on pure "
     "white background with generous margin, clean closed cutout, no text, "
     "no labels, no boat, no character, no scenery"),
    ("crab_claw", 771104,
     "giant crab claw hanging down from a wooden dock post, open pincer, "
     "orange-red shell, side view, hand-painted cartoon game asset, thick rough "
     "dark brown ink outline, flat cel colours, isolated on pure white "
     "background with generous margin, clean closed cutout, no text, no labels, "
     "no scenery, no character"),
]

def main() -> int:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    WF_DIR.mkdir(parents=True, exist_ok=True)
    only = sys.argv[1:] or [i[0] for i in ITEMS]
    for name, seed, prompt in ITEMS:
        if name not in only:
            continue
        wf = json.loads(TEMPLATE.read_text(encoding="utf-8"))
        wf["6"]["inputs"]["text"] = prompt
        wf["7"]["inputs"]["text"] = NEG
        wf["9"]["inputs"]["seed"] = seed
        wf["9"]["inputs"]["steps"] = 28
        wf["11"]["inputs"]["filename_prefix"] = "pipeline/tbb_obstacle_" + name
        wf_path = WF_DIR / ("workflow_obstacle_%s.json" % name)
        wf_path.write_text(json.dumps(wf, ensure_ascii=False, indent=2),
                           encoding="utf-8")
        out = OUT_DIR / ("obstacle_%s.png" % name)
        t0 = time.time()
        print("GENERATE", name, "->", out, flush=True)
        rc = subprocess.call([PY, str(TOOL), str(wf_path), str(out), "--wait", "1200"])
        print("DONE", name, "rc=%d" % rc, "%.0fs" % (time.time() - t0), flush=True)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
