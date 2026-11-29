"""导出乌龟当前游戏用件 + 整图，打成 ZIP（2026-11-26）。

内容：
  parts/        拆件原图（游戏 rig 直接用的 6 件 + 2 张表情层）
  tail_frames/  当前在游戏里播放的旋转尾巴帧 tail_rot_00..05
  hit/          撞晕用的换头图 + 两只转圈眼 + 火星特效
  full/         整图：按 pose4.json 合成（透明底 + 淡蓝底各一张）
  rig_pose4.json  拆件的摆放数据（x/y/rot/s/pivot），照着它才能拼回原样
  README.txt

输出：deliver/turtle_pack_2026-11-26.zip
"""
import json
import math
import os
import shutil
import zipfile

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
POSE = os.path.join(ROOT, "art_source", "pose", "pose4.json")
OUT_DIR = os.path.join(ROOT, "deliver", "turtle_pack_2026-11-26")
ZIP = os.path.join(ROOT, "deliver", "turtle_pack_2026-11-26.zip")

PARTS = [
    ("t_shell", "art_source/turtle/龟壳.png"),
    ("t_head", "art_source/turtle/乌龟头.png"),
    ("t_neck", "art_source/turtle/乌龟脖子与龟壳连接出补缝隙.png"),
    ("t_front_fin", "art_source/turtle/前脚.png"),
    ("t_rear_fin", "art_source/turtle/后脚.png"),
    ("t_tail", "art_source/turtle/尾巴.png"),
    ("t_face_eyes", "art_source/_review/t_face_eyes_396.png"),
    ("t_face_mouth", "art_source/_review/t_face_mouth_396.png"),
]
TAIL_DIR = "assets/art/turtle_tail"
HIT_DIR = "assets/art/turtle_hit"
SS = 2.0  # 整图按 rig 的 2 倍导出，够清晰

parts = {p["id"]: p for p in json.load(open(POSE, encoding="utf-8"))["parts"]}


def chain_pos(pid):
    """返回该件的 rig 位置和累计旋转（度），只处理一层父级链。"""
    if pid == "t_shell":
        p = parts[pid]
        return (float(p["x"]), float(p["y"])), -float(p["rot"])
    chain = []
    cur = pid
    while cur != "t_shell":
        chain.append(cur)
        cur = {"t_neck": "t_shell", "t_head": "t_neck",
               "t_face_eyes": "t_head", "t_face_mouth": "t_head"}.get(cur, "t_shell")
    pos, rot = chain_pos("t_shell")
    for c in reversed(chain):
        cp = parts[c]
        par = {"t_neck": "t_shell", "t_head": "t_neck",
               "t_face_eyes": "t_head", "t_face_mouth": "t_head"}.get(c, "t_shell")
        pp = parts[par]
        rel = (float(cp["x"]) - float(pp["x"]), float(cp["y"]) - float(pp["y"]))
        a = math.radians(-float(pp["rot"]))
        rel = (rel[0] * math.cos(a) - rel[1] * math.sin(a),
               rel[0] * math.sin(a) + rel[1] * math.cos(a))
        pos = (pos[0] + rel[0], pos[1] + rel[1])
        rot = rot + (-float(cp["rot"])) - (-float(pp["rot"]))
    return pos, rot


def affine(pid, origin_rig):
    """图像像素 -> 原始贴图坐标。origin_rig 是图像左上角在 rig 里的位置。"""
    p = parts[pid]
    (bx, by), rot = chain_pos(pid)
    s = float(p["s"])
    pv = (float(p["pivot"][0]), float(p["pivot"][1]))
    a = math.radians(rot)
    ca, sa = math.cos(a), math.sin(a)

    def inv(px, py):
        rx = px / SS + origin_rig[0] - bx
        ry = py / SS + origin_rig[1] - by
        dx = rx * ca + ry * sa
        dy = -rx * sa + ry * ca
        return pv[0] + dx / s, pv[1] + dy / s

    o, ax, ay = inv(0, 0), inv(1, 0), inv(0, 1)
    return (ax[0] - o[0], ay[0] - o[0], o[0],
            ax[1] - o[1], ay[1] - o[1], o[1])


def build_full(tail_file, bg=None):
    """按游戏里的层序合成整图：尾 → 后脚 → 前脚 → 壳 → 脖子 → 头 → 表情。"""
    # 按游戏里的 z_index 从低到高：尾0 脖1 后脚2 头3 表情(头+1) 前脚4 壳5
    layer = ["t_tail", "t_neck", "t_rear_fin", "t_head", "t_face_eyes",
             "t_face_mouth", "t_front_fin", "t_shell"]
    tex = {pid: os.path.join(ROOT, fn) for pid, fn in PARTS}
    tex["t_tail"] = tail_file
    # 取景：所有件的 rig 包围盒
    lo = [1e9, 1e9]
    hi = [-1e9, -1e9]
    for pid in layer:
        im = Image.open(tex[pid]).convert("RGBA")
        bb = im.split()[3].getbbox()
        p = parts[pid]
        (bx, by), rot = chain_pos(pid)
        a = math.radians(rot)
        for qx in (bb[0], bb[2]):
            for qy in (bb[1], bb[3]):
                dx = (qx - float(p["pivot"][0])) * float(p["s"])
                dy = (qy - float(p["pivot"][1])) * float(p["s"])
                rx = bx + dx * math.cos(a) - dy * math.sin(a)
                ry = by + dx * math.sin(a) + dy * math.cos(a)
                lo[0] = min(lo[0], rx)
                lo[1] = min(lo[1], ry)
                hi[0] = max(hi[0], rx)
                hi[1] = max(hi[1], ry)
    pad = 12
    origin = (lo[0] - pad, lo[1] - pad)
    w = int((hi[0] - lo[0] + pad * 2) * SS)
    h = int((hi[1] - lo[1] + pad * 2) * SS)
    base = Image.new("RGBA", (w, h), bg if bg else (0, 0, 0, 0))
    for pid in layer:
        im = Image.open(tex[pid]).convert("RGBA")
        base.alpha_composite(im.transform((w, h), Image.AFFINE,
                                         affine(pid, origin),
                                         resample=Image.BICUBIC))
    return base


def main():
    if os.path.isdir(OUT_DIR):
        shutil.rmtree(OUT_DIR)
    for sub in ("parts", "tail_frames", "hit", "full"):
        os.makedirs(os.path.join(OUT_DIR, sub), exist_ok=True)

    zh = {
        "t_shell": "龟壳.png", "t_head": "乌龟头.png", "t_neck": "脖子补缝.png",
        "t_front_fin": "前脚.png", "t_rear_fin": "后脚.png",
        "t_tail": "尾巴（静止）.png", "t_face_eyes": "表情_眼睛.png",
        "t_face_mouth": "表情_嘴.png",
    }
    for pid, fn in PARTS:
        src = os.path.join(ROOT, fn)
        shutil.copy2(src, os.path.join(OUT_DIR, "parts", zh[pid]))
    for i in range(6):
        fn = "tail_rot_%02d.png" % i
        shutil.copy2(os.path.join(ROOT, TAIL_DIR, fn),
                     os.path.join(OUT_DIR, "tail_frames", "旋转尾巴_%02d.png" % i))
    zh_hit = {"hit_head.png": "撞晕头.png", "hit_eye_l.png": "撞晕眼_左.png",
              "hit_eye_r.png": "撞晕眼_右.png", "hit_fx.png": "撞击火星.png"}
    for fn, out in zh_hit.items():
        shutil.copy2(os.path.join(ROOT, HIT_DIR, fn), os.path.join(OUT_DIR, "hit", out))
    shutil.copy2(POSE, os.path.join(OUT_DIR, "拆件摆放.json"))

    full = build_full(os.path.join(ROOT, TAIL_DIR, "tail_rot_03.png"))
    full.save(os.path.join(OUT_DIR, "full", "乌龟整图_透明底.png"))
    full_bg = build_full(os.path.join(ROOT, TAIL_DIR, "tail_rot_03.png"),
                         bg=(198, 228, 246, 255))
    full_bg.convert("RGB").save(os.path.join(OUT_DIR, "full", "乌龟整图_淡蓝底.png"))

    readme = """TURBBIT BRO! 乌龟当前用件（2026-11-26）
==========================================

parts/     拆件原图，游戏里的乌龟就是这些零件叠出来的。
           尺寸统一是 396x378 画布，画面位置已经按游戏摆好。
             龟壳.png            最上层，盖住脖子和头根
             乌龟头.png          头
             脖子补缝.png        脖子与壳之间的补缝
             前脚.png            前脚（在壳前面）
             后脚.png            后脚（在壳后面）
             尾巴（静止）.png     不游动时显示的原尾巴
             表情_眼睛.png / 表情_嘴.png   表情层，挂在头上、盖住原眼睛和嘴

tail_frames/
           游动时播放的旋转尾巴，6 帧，按 2→3→4→5→4→3 循环，
           每帧 396x378，扇根固定在 (300,318)。

hit/       被撞时换的头 + 两只转圈眼 + 火星特效
             撞晕头.png  撞晕眼_左.png  撞晕眼_右.png  撞击火星.png

full/      整图：按游戏里的层序和摆位真实合成
             乌龟整图_透明底.png  透明底，2 倍分辨率（1002x499）
             乌龟整图_淡蓝底.png  淡蓝底 #C6E4F6，同尺寸
           层序（下到上）：尾巴 → 脖子 → 后脚 → 头 → 表情 → 前脚 → 龟壳

拆件摆放.json
           每个件的 x / y / rot / s / pivot。pivot 是旋转支点，
           s 是缩放；少了这个文件零件拼不回原样。

游戏内屏幕缩放：rig 的 SCALE = 0.40，整图显示尺寸约为导出尺寸的 1/5。
"""
    open(os.path.join(OUT_DIR, "说明.txt"), "w", encoding="utf-8").write(readme)

    os.makedirs(os.path.dirname(ZIP), exist_ok=True)
    if os.path.exists(ZIP):
        os.remove(ZIP)
    with zipfile.ZipFile(ZIP, "w", zipfile.ZIP_DEFLATED) as z:
        for base, _, files in os.walk(OUT_DIR):
            for f in files:
                full_path = os.path.join(base, f)
                z.write(full_path, os.path.relpath(full_path, os.path.dirname(OUT_DIR)))
    print("zip:", ZIP, os.path.getsize(ZIP), "bytes")
    print("full size:", full.size)


if __name__ == "__main__":
    main()
