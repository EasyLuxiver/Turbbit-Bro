"""生成音效对照表 xlsx。

用法：
    python -I tools/make_audio_map_xlsx.py [输出路径]

三张表：
- 事件清单：每个事件 ID / 触发时机 / 代码位置 / 目前接的音频文件 / 代码音量
- audio素材：素材包里每个 wav 的时长、大小、频谱重心、猜的用途
- 怎么接：命名与格式约定
"""
import glob
import os
import sys
import wave

import numpy as np
import xlsxwriter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(
    ROOT, "docs", "reports", "AUDIO-MAP-2026-11-25.xlsx")

# 事件 ID, 什么时候触发, 代码位置, 目前接的音频文件, 代码音量, 备注
EVENTS = [
    ("bird_screech", "海鸥前摇", "race.gd:8879", "（无）", "-4", ""),
    ("bird_dive", "海鸥俯冲", "race.gd:8886", "（无）", "-4", ""),
    ("catch", "乌龟接住兔子", "race.gd:2421", "（无）", "-3", ""),
    ("fail_sting", "失败结算页打开", "fail.gd:20", "（无）", "-3", ""),
    ("finish", "冲线", "race.gd:2257", "（无）", "-2", ""),
    ("hit_hard", "乌龟撞障碍 / 硬直", "race.gd:4978；game_manager.gd:310",
     "（无）", "-8", ""),
    ("hit_soft_01", "兔子轻撞 / 撞开 / 教学危险拍",
     "race.gd:3211/4978；tutorial.gd:170", "hit_soft_01.wav", "-8", ""),
    ("hit_soft_02", "兔子轻撞反馈（去重）", "race.gd:4968", "（无）", "-10", ""),
    ("oxygen_low", "氧气告急", "race.gd:3772", "（无）", "-5", ""),
    ("rabbit_jump_01", "兔子起跳（所有跳跃路径）",
     "race.gd:2485/2496/2507/2576/1489/3947/4094/5463",
     "rabbit_jump_01.wav", "-4", ""),
    ("rabbit_land", "兔子落壳 / 落地", "race.gd:5033；intro_scene.gd:191",
     "rabbit_land.wav", "-5", ""),
    ("rescue_fail", "救援失败", "race.gd:2799", "（无）", "-4", ""),
    ("result_sting", "结算页打开", "result.gd:34", "（无）", "-3", ""),
    ("shark_bite", "鲨鱼咬中", "race.gd:8445", "（无）", "-3", ""),
    ("shark_tell", "鲨鱼预警（已移除，不播）", "—", "（无）", "—", "要不要恢复"),
    ("shift", "玩家按 SHIFT 换人", "game_manager.gd:toggle_control",
     "shift.wav", "-6", ""),
    ("splash_big_02", "入水（落水 / 开场入水）",
     "race.gd:2729；intro_scene.gd:153", "（无）", "-1.5", ""),
    ("splash_small", "小水花（无调用）", "—", "（无）", "—", ""),
    ("stamina_exhausted", "体力耗尽", "race.gd:1771", "（无）", "-4", ""),
    ("turtle_dive", "乌龟下潜【循环】", "race.gd _process", "turtle_dive.wav",
     "-12", "循环播放"),
    ("turtle_leap", "乌龟跃起", "race.gd:1745", "（无）", "-4", ""),
    ("turtle_surface", "乌龟上浮", "race.gd _process；race.gd:4806",
     "turtle_surface.wav", "-7", ""),
    ("ui_move", "菜单选项焦点", "menu.gd:315", "（无）", "-8", ""),
    ("ui_pause", "暂停", "game_manager.gd:362", "（无）", "-6", ""),
    ("ui_resume", "继续", "game_manager.gd:367", "（无）", "-6", ""),
    ("zone_enter", "进入新区域", "race.gd:1847", "（无）", "-4", ""),
    ("glass_break", "连环画结尾药水摔碎", "待接 opening_comic.gd", "（无）", "-1.5", ""),
]

GUESS = {
    "catch.wav": "乌龟接住兔子",
    "countdown.wav": "倒计时（暂无事件）",
    "eel_attack.wav": "鳗鱼攻击（暂无事件）",
    "fail.wav": "失败 / 失误",
    "finish.wav": "冲线",
    "hit_hard .wav": "重撞",
    "hit_soft.wav": "轻撞",
    "mistake.wav": "失误",
    "oxygen_low.wav": "氧气低",
    "rabbit_jump_01.wav": "兔子跳",
    "rabbit_land.wav": "兔子落地",
    "shark_bite.wav": "鲨鱼咬",
    "shark_tell.wav": "鲨鱼预警",
    "splash_big_01.wav": "大水花 1",
    "splash_big_02.wav": "大水花 2",
    "stamina_depleted.wav": "体力耗尽",
    "turtle_dive.wav": "乌龟下潜",
    "turtle_leap.wav": "乌龟跃起",
    "turtle_surface.wav": "乌龟上浮",
    "ui_confirm.wav": "按钮确认",
}


def info(path):
    try:
        w = wave.open(path, "rb")
        n, sr, ch = w.getnframes(), w.getframerate(), w.getnchannels()
        d = np.frombuffer(w.readframes(n), np.int16).astype(np.float32)
        if ch > 1:
            d = d.reshape(-1, ch).mean(axis=1)
        spec = np.abs(np.fft.rfft(d * np.hanning(len(d))))
        fr = np.fft.rfftfreq(len(d), 1.0 / sr)
        return round(n / sr, 2), float((spec * fr).sum() / max(spec.sum(), 1e-9))
    except Exception:
        return "", ""


def main():
    wb = xlsxwriter.Workbook(OUT)
    bold = wb.add_format({"bold": True, "bg_color": "#E8EEF5", "border": 1})
    wrap = wb.add_format({"text_wrap": True, "valign": "top", "border": 1})
    cell = wb.add_format({"valign": "top", "border": 1})
    have = wb.add_format({"valign": "top", "border": 1, "bg_color": "#E6F4EA"})
    miss = wb.add_format({"valign": "top", "border": 1, "bg_color": "#FCE8E6"})

    ws = wb.add_worksheet("事件清单")
    ws.set_column(0, 0, 5)
    ws.set_column(1, 2, 22)
    ws.set_column(3, 3, 34)
    ws.set_column(4, 5, 16)
    ws.set_column(6, 6, 26)
    ws.set_column(7, 7, 18)
    for c, h in enumerate(
            ["#", "事件 ID", "什么时候触发", "代码位置",
             "目前接的音频文件", "代码音量", "备注"]):
        ws.write(0, c, h, bold)
    for i, (eid, when, where, cur, vol, note) in enumerate(EVENTS, 1):
        f = have if cur != "（无）" else miss
        ws.write(i, 0, i, cell)
        ws.write(i, 1, eid, cell)
        ws.write(i, 2, when, wrap)
        ws.write(i, 3, where, wrap)
        ws.write(i, 4, cur, f)
        ws.write(i, 5, vol, cell)
        ws.write(i, 6, note, wrap)

    ws2 = wb.add_worksheet("audio素材")
    ws2.set_column(0, 0, 30)
    ws2.set_column(1, 5, 14)
    ws2.set_column(6, 6, 22)
    for c, h in enumerate(
            ["文件名", "时长(s)", "大小(B)", "频谱重心(Hz)", "猜的用途", "在哪"]):
        ws2.write(0, c, h, bold)
    r = 1
    for p in sorted(glob.glob(os.path.join(
            ROOT, "art_source", "_incoming", "audio_1124c", "*.wav"))):
        n = os.path.basename(p)
        dur, cent = info(p)
        ws2.write(r, 0, n, cell)
        ws2.write(r, 1, dur, cell)
        ws2.write(r, 2, os.path.getsize(p), cell)
        ws2.write(r, 3, round(cent), cell)
        ws2.write(r, 4, GUESS.get(n, ""), wrap)
        ws2.write(r, 5, "audio(3)", cell)
        r += 1
    for p in sorted(glob.glob(os.path.join(ROOT, "assets", "audio", "*.wav"))):
        n = os.path.basename(p)
        dur, cent = info(p)
        ws2.write(r, 0, n, cell)
        ws2.write(r, 1, dur, cell)
        ws2.write(r, 2, os.path.getsize(p), cell)
        ws2.write(r, 3, round(cent), cell)
        ws2.write(r, 4, "（已接入）", wrap)
        ws2.write(r, 5, "assets/audio", cell)
        r += 1

    ws3 = wb.add_worksheet("怎么接")
    ws3.set_column(0, 0, 110)
    for i, t in enumerate([
        "1. 文件名 = 事件 ID，放进 TURBBIT/assets/audio/ 就自动生效，不用改代码。",
        "2. 只有“事件清单”里的 ID 会被触发；其他文件不会被播放。",
        "3. 48kHz / 16bit / wav 最稳。",
        "4. turtle_dive 是唯一循环音，请保证首尾能接。",
        "5. 换完告诉我，我用 --audio-log 把实际播放时间点对给你。",
    ]):
        ws3.write(i, 0, t)
    wb.close()
    print("saved", OUT)


if __name__ == "__main__":
    main()
