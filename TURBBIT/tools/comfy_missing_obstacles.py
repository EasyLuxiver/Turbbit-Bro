# -*- coding: utf-8 -*-
"""Base art for the procedural (texture-less) obstacle identities.

One image per in-game obstacle identity:
buoy / drift_crate / mooring_pontoon / sluice_gate / cargo_net / canal_eel.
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

STYLE = ("hand-painted cartoon game asset, thick rough dark brown ink outline, "
         "flat cel colours, isolated on pure white background with generous "
         "margin, clean closed cutout, no text, no labels, no scenery, "
         "no character, no logo, no watermark")
NEG = ("text, letters, numbers, logo, watermark, signature, multiple objects, "
       "background scenery, gradient, glossy plastic, 3d render, photograph, "
       "blurry, soft airbrush, thin faint outline, cropped, cut off, extra limbs")

ITEMS = [
    ("buoy", 773101,
     "cartoon mooring buoy floating on the sea, round red and cream striped body, "
     "short rope loop, small metal ring on top, side view, " + STYLE),
    ("drift_crate", 773102,
     "cartoon wooden cargo crate floating on the sea, tilted, rope tied around "
     "it, a few planks, side view, " + STYLE),
    ("mooring_pontoon", 773103,
     "cartoon small wooden floating pontoon platform, rope railing, anchor chain "
     "hanging below, side view, " + STYLE),
    ("sluice_gate", 773104,
     "cartoon wooden canal lock gate, heavy timber door with iron bolts, a gap "
     "under the bottom edge, side view, " + STYLE),
    ("cargo_net", 773105,
     "cartoon cargo net hanging from a metal hook, filled with wooden crates, "
     "dockside crane load, side view, " + STYLE),
    ("canal_eel", 773106,
     "cartoon moray eel emerging from a stone canal wall, long dark green body, "
     "open mouth with small teeth, side view, " + STYLE),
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
