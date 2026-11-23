"""Apply the producer's 2026-11-23 second text pass (fail/result) to locale.gd."""
import re

LOCALE = r'D:\GAMESTUDIO\TURBBIT\scripts\autoload\locale.gd'
BS = chr(92)

UPDATES = {
    'fail.sub': ('氧气耗尽了。', "OUT OF AIR."),
    'fail.sub_bonk': ('连续的撞击使我晕厥。', "TOO MANY HITS. I'M OUT."),
    'fail.reason_oxygen': ('', ''),
    'fail.reason_bonk': ('', ''),
    'result.title': ('追到了吗？', 'DID WE CATCH HIM?'),
    'result.chase_result': ('（龟壳）：看起来没有', "(SHELL): DOESN'T LOOK LIKE IT"),
    'grade.S': ('干的漂亮！追上他了', 'NICE ONE! WE GOT HIM'),
    'grade.A': ('海上冲浪挺有趣', "SURFING'S FUN"),
    'grade.B': ('看来还得加把劲', 'GOTTA PUSH HARDER'),
    'grade.C': ('这不是我们的实力吧？', "THAT WASN'T US, WAS IT?"),
    'grade.D': ('魔法师一去不复返，只留下我暴躁的龟壳哥们',
                "THE WIZARD'S GONE. LEFT ME WITH A GRUMPY SHELL."),
    'result.total': ('这局 {0} 分', '{0} POINTS THIS RUN'),
    'result.time': ('追了 {0} 秒', '{0} s CHASE'),
    'result.passes': ('过了 {0} 个', '{0} CLEAN'),
    'result.mistakes': ('摔了 {0} 次', '{0} SPILLS'),
    'result.best': ('最快 {0} 秒 · 最少摔 {1} 次 · 连击 {2}',
                    'BEST {0} s · FEWEST SPILLS {1} · BEST STREAK {2}'),
    'result.again': ('再来', 'AGAIN'),
    'result.menu': ('调整一下', 'MAIN MENU'),
    'result.retry': ('R 再来 · M 调整一下', 'R AGAIN · M MAIN MENU'),
    'result.new_time': ('新纪录', 'NEW RECORD'),
    'result.new_streak': ('连击新高', 'NEW STREAK'),
    'result.try_line': ('我们少点失误，说不定就能追上他了。',
                        "FEWER MISTAKES AND WE'LL CATCH HIM."),
}


def find_entry(text, key):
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
            elif ch == BS:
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


def esc(s):
    return s.replace(BS, BS * 2).replace('"', BS + '"')


def replace_value(block, field, value):
    m = re.search(r'"' + field + r'":\s*"([^"]*)"', block)
    if not m:
        return block
    return block[:m.start(1)] + esc(value) + block[m.end(1):]


text = open(LOCALE, encoding='utf-8').read()
for key, (zh, en) in UPDATES.items():
    span = find_entry(text, key)
    if span is None:
        print('MISSING', key)
        # add a single-line entry near the end of the result block
        continue
    a, b = span
    block = text[a:b]
    block = replace_value(block, 'zh', zh)
    block = replace_value(block, 'en', en)
    text = text[:a] + block + text[b:]

if '"result.try_line"' not in text:
    anchor = '"result.try_snack"'
    i = text.find(anchor)
    if i >= 0:
        j = text.find('},', i)
        insert = ('\n\t"result.try_line": {"zh": "%s", "en": "%s"},'
                  % (esc(UPDATES['result.try_line'][0]),
                     esc(UPDATES['result.try_line'][1])))
        text = text[:j + 2] + insert + text[j + 2:]

open(LOCALE, 'w', encoding='utf-8').write(text)
print('locale updated', len(UPDATES))
