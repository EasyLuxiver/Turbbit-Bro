import re, sys, io, zipfile
import xml.etree.ElementTree as ET

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8', errors='replace')
BS = chr(92)

txt = open(r'D:\GAMESTUDIO\TURBBIT\scripts\autoload\locale.gd.before-text-pass',
           encoding='utf-8').read()
entries = {}
for m in re.finditer(r'"([^"]+)":\s*\{', txt):
    key = m.group(1)
    sub = txt[m.end():m.end() + 2000]
    zm = re.search(r'"zh":\s*"([^"]*)"', sub, re.S)
    if not zm:
        continue
    v = zm.group(1)
    v = v.replace(BS + 'n', chr(10)).replace(BS + '"', '"').replace(BS + BS, BS)
    entries[key] = v
print('before entries', len(entries))

NS = '{http://schemas.openxmlformats.org/spreadsheetml/2006/main}'
z = zipfile.ZipFile(r'D:\Luxiver_OS\game_copy_first67.xlsx')
shared = []
r = ET.fromstring(z.read('xl/sharedStrings.xml'))
for si in r.findall(NS + 'si'):
    shared.append(''.join(t.text or '' for t in si.iter(NS + 't')))
sh = ET.fromstring(z.read('xl/worksheets/sheet1.xml'))


def norm(s):
    for ch in [' ', '\n', '\r', '\t', '↵']:
        s = s.replace(ch, '')
    return s


same = 0
diff = []
for row in sh.iter(NS + 'row'):
    cells = {}
    for c in row.findall(NS + 'c'):
        ref = c.get('r')
        col = re.match(r'[A-Z]+', ref).group()
        v = c.find(NS + 'v')
        t = c.get('t')
        if t == 's' and v is not None:
            val = shared[int(v.text)]
        elif t == 'inlineStr':
            val = ''.join(x.text or '' for x in c.iter(NS + 't'))
        else:
            val = v.text if v is not None else ''
        cells[col] = val
    key = cells.get('C', '').strip()
    d = cells.get('D', '')
    if key in entries:
        if norm(entries[key]) == norm(d):
            same += 1
        else:
            diff.append((key, entries[key][:50], d[:50]))
print('same as pre-pass:', same, 'different:', len(diff))
for x in diff[:20]:
    print('DIFF', x)
