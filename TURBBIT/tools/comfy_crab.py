"""用 ComfyUI + Qwen-Edit 把螃蟹木塔底图重画成正式美术（2026-11-26）。

底图：screenshots/_ref_crab_tower.png（按游戏绘制代码复刻）
已拷到 ComfyUI input/crab_ref_1126.png。
用法：python tools/comfy_crab.py [变体数]
输出：screenshots/crab_gen/tower_v{n}.png
"""
import json
import os
import sys
import time
import urllib.request

SRV = "http://127.0.0.1:8188"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "screenshots", "crab_gen")
REF = "crab_ref_1126.png"
N = int(sys.argv[1]) if len(sys.argv) > 1 else 4

PROMPT = (
    "Redraw this into a polished hand-drawn 2D side-view game asset. "
    "A wooden dock tower made of two vertical weathered wooden posts with a "
    "horizontal plank platform on top, and a cartoon red crab sitting on the "
    "platform with both big claws raised. Keep the same silhouette, the same "
    "two posts and the same platform position. Style: thick dark-brown ink "
    "outlines, flat cel-shaded colors, warm brown wood with grain lines, "
    "slightly worn edges, cute cartoon proportions, clean hand-painted look. "
    "Flat plain light blue background (#C6E4F6), nothing else in the frame, "
    "no ground shadow, no text, no watermark."
)
NEG = ("3d, photo, realistic, gradient background, extra objects, text, "
       "watermark, blurry, frame, border")

SEEDS = [20261126, 771013, 440221, 918337]


def graph(seed: int) -> dict:
    return {
        "1": {"class_type": "UnetLoaderGGUF",
              "inputs": {"unet_name": "qwen-image-edit-multiple-angles-Q4_K_M.gguf"}},
        "2": {"class_type": "ModelSamplingAuraFlow",
              "inputs": {"model": ["1", 0], "shift": 3.0}},
        "3": {"class_type": "CFGNorm",
              "inputs": {"model": ["2", 0], "strength": 1.0}},
        "4": {"class_type": "CLIPLoaderGGUF",
              "inputs": {"clip_name": "Qwen2.5-VL-7B-Instruct-q4_0.gguf",
                         "type": "qwen_image"}},
        "5": {"class_type": "VAELoader", "inputs": {"vae_name": "qwen_image_vae.safetensors"}},
        "6": {"class_type": "LoadImage", "inputs": {"image": REF}},
        "7": {"class_type": "ImageScaleToTotalPixels",
              "inputs": {"image": ["6", 0], "upscale_method": "lanczos",
                         "megapixels": 0.6, "resolution_steps": 1}},
        "8": {"class_type": "VAEEncode", "inputs": {"pixels": ["7", 0], "vae": ["5", 0]}},
        "9": {"class_type": "TextEncodeQwenImageEditPlus",
              "inputs": {"clip": ["4", 0], "vae": ["5", 0], "image1": ["7", 0],
                         "prompt": PROMPT}},
        "10": {"class_type": "TextEncodeQwenImageEditPlus",
               "inputs": {"clip": ["4", 0], "vae": ["5", 0], "image1": ["7", 0],
                          "prompt": NEG}},
        "11": {"class_type": "KSampler",
               "inputs": {"model": ["3", 0], "positive": ["9", 0], "negative": ["10", 0],
                          "latent_image": ["8", 0], "seed": seed, "steps": 8, "cfg": 1.0,
                          "sampler_name": "euler", "scheduler": "simple", "denoise": 1.0}},
        "12": {"class_type": "VAEDecode", "inputs": {"samples": ["11", 0], "vae": ["5", 0]}},
        "13": {"class_type": "SaveImage",
               "inputs": {"images": ["12", 0], "filename_prefix": "pipeline/crab_tower"}},
    }


def post(path: str, payload: dict) -> dict:
    req = urllib.request.Request(SRV + path, data=json.dumps(payload).encode(),
                                 headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=120) as r:
        return json.loads(r.read().decode())


def get(path: str) -> dict:
    with urllib.request.urlopen(SRV + path, timeout=60) as r:
        return json.loads(r.read().decode())


def wait(pid: str):
    while True:
        h = get("/history/" + pid)
        if pid in h:
            return h[pid]
        time.sleep(3)


def main():
    os.makedirs(OUT, exist_ok=True)
    for i in range(N):
        seed = SEEDS[i % len(SEEDS)] + i * 101
        pid = post("/prompt", {"prompt": graph(seed),
                               "client_id": "crab-%d" % seed})["prompt_id"]
        print("submitted", i + 1, "seed", seed, "id", pid, flush=True)
        res = wait(pid)
        files = res.get("outputs", {}).get("13", {}).get("images", [])
        for f in files:
            url = "%s/view?filename=%s&subfolder=%s&type=output" % (
                SRV, f["filename"], f.get("subfolder", ""))
            dst = os.path.join(OUT, "tower_v%d.png" % (i + 1))
            with urllib.request.urlopen(url, timeout=120) as r, open(dst, "wb") as w:
                w.write(r.read())
            print("saved", dst, flush=True)


if __name__ == "__main__":
    main()
