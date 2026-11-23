"""Full player-facing text inventory: every locale key, grouped, with a
flag for whether the producer's 01:46 dump covers it."""
import json
import sys
import io

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', errors='replace')
LOC = r'D:\GAMESTUDIO\TURBBIT\docs\reports\locale_dump.json'
USER = r'D:\Luxiver_OS\user_edits.json'
OUT = r'D:\GAMESTUDIO\TURBBIT\docs\reports\text-inventory-2026-11-23.md'

loc = json.load(open(LOC, encoding='utf-8'))
user = json.load(open(USER, encoding='utf-8'))

groups = {
    'comic': '开场漫画', 'intro': '开场分镜', 'tutorial': '教学',
    'menu': '主菜单/设置', 'credits': '制作人员名单',
    'pause': '暂停/帮助', 'hint': '正赛底部提示', 'prompt': '正赛指令提示',
    'feedback': '正赛反馈', 'banner': '大字反馈', 'center': '中央提示',
    'world': '世界/交互', 'hud': 'HUD', 'hazard': '障碍名', 'lesson': '障碍教学',
    'sleep': '失控/走神', 'bro': '兄弟喊话', 'fail': '失败页', 'result': '结算页',
    'grade': '等级', 'state': '状态名', 'accident': '事故名', 'opening': '开场',
    'settings': '设置', 'quit': '退出确认', 'shark': '鲨鱼',
}

by_group = {}
for k in sorted(loc):
    zh = loc[k].get('zh', '')
    if not zh.strip():
        continue
    g = k.split('.')[0]
    by_group.setdefault(g, []).append(k)

lines = ['# 玩家可见文本全量清单（2026-11-23）', '']
lines.append('标记：`[你改过]` = 01:46 dump 里有的；`[无记录]` = 没有你的编辑记录。')
lines.append('')
for g in sorted(by_group):
    title = groups.get(g, g)
    lines.append('## %s（%s）' % (title, g))
    lines.append('')
    for k in by_group[g]:
        zh = loc[k].get('zh', '').replace('\n', ' ↵ ')
        u = str(user.get(k, '')).strip()
        if u and u != '不明白意思':
            mark = ' [你改过]' if u == zh else ' [你改过→现在的不是你的版本]'
        else:
            mark = ' [无记录]'
        lines.append('- `%s` — %s%s' % (k, zh, mark))
    lines.append('')

open(OUT, 'w', encoding='utf-8').write('\n'.join(lines))
print('written', OUT)
print('keys', sum(len(v) for v in by_group.values()))
fail = [k for k in loc if k.startswith(('fail.', 'result.'))]
print('fail/result keys', len(fail))
