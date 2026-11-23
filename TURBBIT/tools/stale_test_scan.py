"""Find test scripts that reference locale keys which no longer exist."""
import json
import re
import os
import sys
import io

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', errors='replace')
loc = json.load(open(r'D:\GAMESTUDIO\TURBBIT\docs\reports\locale_dump.json',
                     encoding='utf-8'))
keys = set(loc)
base = r'D:\GAMESTUDIO\TURBBIT\scripts\test'
pat = re.compile(r'"([a-z][a-z0-9_]*\.[a-z0-9_.]+)"')
hits = {}
for fn in sorted(os.listdir(base)):
    if not fn.endswith('.gd'):
        continue
    path = os.path.join(base, fn)
    txt = open(path, encoding='utf-8', errors='replace').read()
    cands = set(pat.findall(txt))
    missing = [c for c in cands if c not in keys and c.count('.') >= 1]
    # keep only things that look like locale ids (prefix known groups)
    groups = {'hint', 'feedback', 'lesson', 'hazard', 'banner', 'sleep', 'center',
              'world', 'hud', 'menu', 'pause', 'settings', 'tutorial', 'comic',
              'result', 'grade', 'fail', 'opening', 'accident', 'state', 'bro',
              'intro', 'credits', 'prompt', 'quit'}
    missing = [c for c in missing if c.split('.')[0] in groups]
    if missing:
        hits[fn] = sorted(missing)
for fn, ms in hits.items():
    print(fn, '->', ', '.join(ms))
print('files with missing keys:', len(hits))
