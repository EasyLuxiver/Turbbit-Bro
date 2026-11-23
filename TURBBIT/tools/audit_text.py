"""Audit player-visible text: which strings were never confirmed by the producer.

Inputs:
  - docs/reports/locale_dump.json   current text (from tools/dump_locale.tscn)
  - scripts/autoload/locale.gd.before-text-pass  the original before the cleanup
  - D:/Luxiver_OS/user_edits.json   the producer's 01:46 edits

Output: docs/reports/text-audit-2026-11-23.md
"""
import json
import re
import sys
import io

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', errors='replace')
BS = chr(92)

DUMP = r'D:\GAMESTUDIO\TURBBIT\docs\reports\locale_dump.json'
PRE = r'D:\GAMESTUDIO\TURBBIT\scripts\autoload\locale.gd.before-text-pass'
USER = r'D:\Luxiver_OS\user_edits.json'
OUT = r'D:\GAMESTUDIO\TURBBIT\docs\reports\text-audit-2026-11-23.md'

cur = json.load(open(DUMP, encoding='utf-8'))
user = json.load(open(USER, encoding='utf-8'))

txt = open(PRE, encoding='utf-8').read()
pre = {}
for m in re.finditer(r'"([^"]+)":\s*\{', txt):
    key = m.group(1)
    sub = txt[m.end():m.end() + 2500]
    zm = re.search(r'"zh":\s*"([^"]*)"', sub, re.S)
    if not zm:
        continue
    v = zm.group(1)
    v = v.replace(BS + 'n', chr(10)).replace(BS + '"', '"').replace(BS + BS, BS)
    pre[key] = v


def norm(s):
    return s.replace('\r', '').replace('\n', '').replace(' ', '').replace('↵', '')


new_keys = []
changed_mine = []
shown_keys = []
for k, e in cur.items():
    zh = e.get('zh', '')
    if not zh.strip():
        continue
    shown_keys.append(k)
    if k not in pre:
        new_keys.append((k, zh))
        continue
    if norm(pre[k]) == norm(zh):
        continue
    theirs = str(user.get(k, '')).strip()
    if theirs and norm(theirs) == norm(zh):
        continue
    changed_mine.append((k, zh))

# Group by prefix for readability
def group(rows):
    out = {}
    for k, zh in rows:
        g = k.split('.')[0]
        out.setdefault(g, []).append((k, zh))
    return out


lines = []
lines.append('# 文本审计 2026-11-23')
lines.append('')
lines.append('对比：当前 locale / 清理前备份 / 制作人 01:46 编辑 dump。')
lines.append('下面两节是「没有你编辑记录」的文本，需要你确认或改写。')
lines.append('')
lines.append('## A. 我改过、但没有你的编辑记录')
lines.append('')
for g, rows in sorted(group(changed_mine).items()):
    lines.append('### ' + g)
    for k, zh in rows:
        lines.append('- `%s` — %s' % (k, zh.replace('\n', ' ↵ ')))
    lines.append('')
lines.append('## B. 清理前不存在、后来新增的 key（我写的）')
lines.append('')
for g, rows in sorted(group(new_keys).items()):
    lines.append('### ' + g)
    for k, zh in rows:
        lines.append('- `%s` — %s' % (k, zh.replace('\n', ' ↵ ')))
    lines.append('')

open(OUT, 'w', encoding='utf-8').write('\n'.join(lines))
print('written', OUT)
print('A changed-not-user:', len(changed_mine))
print('B new keys:', len(new_keys))
print('total shown keys:', len(shown_keys))
