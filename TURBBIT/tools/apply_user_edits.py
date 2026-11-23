"""Apply the producer's 01:46 edit dump (user_edits.json) to locale.gd + CSV.

Only the keys listed in APPLY are touched. Keys the producer later changed
(sleep.full_rabbit), deliberately cut (feedback.turbo_switch) or marked
"不明白意思" are skipped.
"""
import json
import csv

LOCALE = r'D:\GAMESTUDIO\TURBBIT\scripts\autoload\locale.gd'
CSV_PATH = r'D:\Luxiver_OS\game_copy.csv'
USER = r'D:\Luxiver_OS\user_edits.json'

APPLY = [
    'pause.help_page_1',
    'pause.help_page_2',
    'pause.help_page_6',
    'fail.line_bonk',
    'hud.coop_release',
    'prompt.rescue_simple',
    'prompt.rescue_dive',
    'feedback.bro_dive',
    'feedback.snack_rabbit',
    'feedback.rescue_auto_fail',
]


def gd_escape(s: str) -> str:
    return (s.replace(chr(92), chr(92) * 2).replace('"', chr(92) + '"')
             .replace('\r', '').replace('\n', chr(92) + 'n'))


def find_entry(text: str, key: str):
    needle = '"' + key + '":'
    i = text.find(needle)
    if i < 0:
        return None
    j = text.find('{', i + len(needle))
    if j < 0:
        return None
    depth = 0
    in_str = False
    esc = False
    k = j
    while k < len(text):
        ch = text[k]
        if in_str:
            if esc:
                esc = False
            elif ch == chr(92):
                esc = True
            elif ch == '"':
                in_str = False
        else:
            if ch == '"':
                in_str = True
            elif ch == '{':
                depth += 1
            elif ch == '}':
                depth -= 1
                if depth == 0:
                    return i, k + 1
        k += 1
    return None


def replace_zh(block: str, new_zh: str) -> str:
    idx = block.find('"zh":')
    if idx < 0:
        return block
    q = block.find('"', idx + 5)
    if q < 0:
        return block
    r = q + 1
    esc = False
    while r < len(block):
        ch = block[r]
        if esc:
            esc = False
        elif ch == chr(92):
            esc = True
        elif ch == '"':
            break
        r += 1
    return block[:q + 1] + gd_escape(new_zh) + block[r:]


def main() -> None:
    user = json.load(open(USER, encoding='utf-8'))
    text = open(LOCALE, encoding='utf-8').read()
    applied = []
    for key in APPLY:
        new = str(user.get(key, '')).strip()
        if not new:
            continue
        span = find_entry(text, key)
        if span is None:
            print('MISSING ENTRY', key)
            continue
        a, b = span
        block = text[a:b]
        text = text[:a] + replace_zh(block, new) + text[b:]
        applied.append(key)
    open(LOCALE, 'w', encoding='utf-8').write(text)
    print('locale applied', len(applied), applied)

    rows = list(csv.reader(open(CSV_PATH, encoding='utf-8-sig')))
    n = 0
    for r in rows:
        if len(r) > 3 and r[2] in APPLY:
            new = str(user.get(r[2], '')).strip()
            if new and r[3] != new:
                r[3] = new
                n += 1
    with open(CSV_PATH, 'w', encoding='utf-8-sig', newline='') as f:
        csv.writer(f).writerows(rows)
    print('csv updated', n)


if __name__ == '__main__':
    main()
