#!/usr/bin/env python3
"""Submit a ComfyUI API workflow, wait for it, and save the first image."""

from __future__ import annotations

import argparse
import json
import sys
import time
import urllib.parse
import urllib.request
from pathlib import Path

BASE = "http://127.0.0.1:8188"


def _get(path: str, timeout: float = 30.0) -> bytes:
    with urllib.request.urlopen(BASE + path, timeout=timeout) as resp:
        return resp.read()


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("workflow")
    ap.add_argument("output")
    ap.add_argument("--wait", type=int, default=900)
    args = ap.parse_args()

    workflow = json.loads(Path(args.workflow).read_text(encoding="utf-8"))
    payload = json.dumps({"prompt": workflow}, ensure_ascii=False).encode("utf-8")
    req = urllib.request.Request(
        BASE + "/prompt", data=payload,
        headers={"Content-Type": "application/json"}, method="POST")
    try:
        with urllib.request.urlopen(req, timeout=30) as resp:
            result = json.loads(resp.read().decode("utf-8"))
    except urllib.error.HTTPError as exc:
        body = exc.read().decode("utf-8", errors="replace")
        print(f"PROMPT REJECTED {exc.code}: {body}", file=sys.stderr)
        return 2
    prompt_id = result.get("prompt_id")
    if not prompt_id:
        print(f"NO PROMPT ID: {result}", file=sys.stderr)
        return 2
    print(f"QUEUED {prompt_id}", flush=True)

    deadline = time.time() + args.wait
    history = None
    while time.time() < deadline:
        time.sleep(3)
        try:
            raw = _get(f"/history/{urllib.parse.quote(prompt_id)}")
            data = json.loads(raw.decode("utf-8"))
        except Exception as exc:
            print(f"poll: {exc}", file=sys.stderr)
            continue
        if prompt_id in data:
            history = data[prompt_id]
            break
        print("RUNNING", flush=True)

    if history is None:
        print("TIMEOUT", file=sys.stderr)
        return 3

    outputs = history.get("outputs", {})
    images = []
    for node in outputs.values():
        images.extend(node.get("images", []))
    if not images:
        print(f"NO IMAGES: {json.dumps(history, ensure_ascii=False)[:2000]}", file=sys.stderr)
        return 4

    image = images[0]
    query = urllib.parse.urlencode({
        "filename": image["filename"],
        "subfolder": image.get("subfolder", ""),
        "type": image.get("type", "output"),
    })
    raw = _get("/view?" + query, timeout=120)
    out = Path(args.output)
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_bytes(raw)
    print(f"SAVED {out} {len(raw)} bytes")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
