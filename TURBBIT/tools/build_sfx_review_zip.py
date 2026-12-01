# -*- coding: utf-8 -*-
import os, shutil, zipfile

SRC = 'assets/audio'
OUT = 'deliver/sfx_review_2026-11-30_v2'
os.makedirs(OUT, exist_ok=True)

items = [
    ("clam_hit", "撞河蚌", "乌龟潜下时撞到河蚌闸"),
    ("wall_hit", "撞墙", "乌龟跃起撞到高墙"),
    ("log_hit", "撞浮木", "乌龟撞到浮木"),
    ("buoy_hit", "撞浮标", "乌龟撞到水面浮标"),
    ("puffer_hit", "撞河豚", "兔子撞到普通河豚"),
    ("hit_hard", "河豚群重击", "撞进暴躁河豚群"),
    ("shark_hit", "鲨鱼咬", "单只鲨鱼或鲨群咬中"),
    ("gull_hit", "撞海鸥", "兔子撞到海鸥"),
    ("bird_screech", "海鸥尖叫", "海鸥俯冲前预警"),
    ("hit_soft_01", "轻撞一", "兔子短硬直"),
    ("hit_soft_02", "轻撞二", "无材质音的软闷撞"),
    ("turtle_bonk", "乌龟撞晕", "壳顶障碍的卡通闷响"),
    ("rescue_fail", "救援失败", "没接住兔子"),
    ("catch", "接住兔子", "乌龟接住兔子落壳"),
    ("rabbit_land", "落壳闷响", "兔子落回壳上或下蹲"),
    ("splash_big_02", "落水大水花", "兔子掉进水里"),
    ("splash_small", "小水花", "上岸或落地"),
    ("turtle_dive", "乌龟下潜", "按↓入水"),
    ("turtle_surface", "乌龟上浮", "松开↓浮出水面"),
    ("rabbit_jump_01", "兔子起跳", "Q弹起跳水声"),
    ("turtle_leap", "起跳嘿声", "兔子或乌龟起跳的人声"),
    ("shift", "换人", "SHIFT 切换角色"),
    ("stamina_exhausted", "体力耗尽", "乌龟力竭"),
    ("oxygen_low", "氧气告急", "氧气进入低值"),
    ("glass_break", "药水摔碎", "连环画瓶子摔碎"),
    ("finish", "冲过终点", "抵达终点"),
    ("result_sting", "结算提示", "结算页开场"),
    ("fail_sting", "失败提示", "失败页开场"),
    ("ui_move", "菜单移动", "菜单上下移动"),
    ("ui_pause", "暂停", "打开暂停"),
    ("ui_resume", "继续", "关闭暂停"),
    ("shark_tell", "鲨鱼瞄准", "预留，目前只做淡出"),
]

readme = [
    "TURBBIT BRO! - 当前游戏在用的音效清单（2026-11-30 v2）",
    "本版更新：12 条撞击音效统一为卡通柔和版",
    "  规格：0.30 s / 12 ms 平滑起音 / 140 ms 余弦柔尾 / 5 kHz 低通 / 峰值 0.85",
    "  覆盖：撞河蚌 撞墙 撞浮木 撞浮标 撞河豚 撞海鸥 河豚群 鲨鱼咬 撞晕 轻撞一 轻撞二 落壳",
    "共 %d 条。文件名格式：序号_中文名（用途）.wav" % len(items),
    "全部来自 assets/audio/，是游戏里实际会触发的音效。",
    "请音乐同学试听，判断哪条需要重做或调整。",
    "",
    "序号  中文名  |  游戏内事件ID  |  用在哪",
    "-" * 60,
]
missing = []
for i, (sid, name, use) in enumerate(items, 1):
    s = os.path.join(SRC, sid + '.wav')
    if not os.path.exists(s):
        missing.append(sid)
        continue
    dst = os.path.join(OUT, "%02d_%s（%s）.wav" % (i, name, use))
    shutil.copyfile(s, dst)
    readme.append("%02d  %s  |  %s  |  %s" % (i, name, sid, use))

with open(os.path.join(OUT, "说明.txt"), 'w', encoding='utf-8-sig') as f:
    f.write("\n".join(readme))

zpath = 'deliver/音效试听_2026-11-30_v2.zip'
with zipfile.ZipFile(zpath, 'w', zipfile.ZIP_DEFLATED) as z:
    for f in sorted(os.listdir(OUT)):
        z.write(os.path.join(OUT, f), f)

print("zip:", os.path.abspath(zpath), os.path.getsize(zpath) // 1024, "KB")
print("files:", len(os.listdir(OUT)))
print("missing:", missing)
