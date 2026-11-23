# -*- coding: utf-8 -*-
"""Seagull / shark variants for producer QC (no octopus variants)."""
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

STYLE = ("hand-painted cartoon game asset, thick rough dark brown ink outline, "
         "flat cel colours, isolated on pure white background with generous "
         "margin, clean closed cutout, no text, no labels, no scenery, "
         "no character, no logo, no watermark")
NEG = ("text, letters, numbers, logo, watermark, signature, multiple creatures, "
       "background scenery, gradient, glossy plastic, 3d render, photograph, "
       "blurry, soft airbrush, thin faint outline, cropped, cut off, extra limbs")

ITEMS = [
    ("seagull_v2", 772201,
     "cartoon seagull gliding side view, wings spread flat, white and gray "
     "feathers, orange beak, sharp angry eye, " + STYLE),
    ("seagull_v3", 772202,
     "cartoon seagull braking in mid air, wings raised high, feathers ruffled, "
     "orange beak open squawking, comedic angry face, " + STYLE),
    ("seagull_v4", 772203,
     "cartoon seagull three-quarter front view diving at the viewer, wings "
     "swept back, white chest, orange beak, furious eyebrows, " + STYLE),
    ("seagull_v5", 772204,
     "cartoon seagull side view perched on a single short wooden post, wings "
     "folded, white and gray body, orange legs, suspicious eye, " + STYLE),
    ("shark_v2", 772301,
     "cartoon tiger shark side view cruising, mouth slightly open, dark slate "
     "blue-gray back, cream belly, tall dorsal fin, " + STYLE),
    ("shark_v3", 772302,
     "cartoon shark lunging upward from below, body vertical, mouth wide open "
     "with blunt teeth, dark blue-gray, cream belly, dramatic angle, " + STYLE),
    ("shark_v4", 772303,
     "cartoon shark three-quarter view close to camera, huge open mouth, small "
     "angry eye, blue-gray skin, cream belly, " + STYLE),
    ("shark_v5", 772304,
     "cartoon tiger shark side view with stripes, scarred snout, mouth closed, "
     "mean grin, dark blue-gray back, cream belly, " + STYLE),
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
