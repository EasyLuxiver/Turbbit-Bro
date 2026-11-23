# 文本审计 2026-11-23

对比：当前 locale / 清理前备份 / 制作人 01:46 编辑 dump。
下面两节是「没有你编辑记录」的文本，需要你确认或改写。

## A. 我改过、但没有你的编辑记录

### hazard
- `hazard.dive_gate` — 水下拱门
- `hazard.high_wall` — 毒触手
- `hazard.low_bird` — 海鸥
- `hazard.low_rock` — 水面障碍
- `hazard.rock_beam` — 礁石 + 横梁

### hint
- `hint.gate_hit` — 龟壳：水下拱门——按住 ↓ 潜过去再松。
- `hint.wall_hit` — 龟壳：毒触手——我先 ↑ 跃，兔子再蹬一下。

### hud
- `hud.coop_now` — {0}，就现在！

### lesson
- `lesson.airbar` — 低横梁：兔子别离开壳。
- `lesson.combo` — 三次干净通过，触发合拍。
- `lesson.reef` — 水下拱门：贴着水面走，别沉下去。

### menu
- `menu.quit` — 退出
- `menu.settings` — 设置

### pause
- `pause.help_title` — 龟壳的巧思

### sleep
- `sleep.full_rabbit` — 兔子：现在的视角变成我了！
- `sleep.zap_short` — 小心前面，现在帮不了你！
- `sleep.zap_switch` — 我被切换了！

### tutorial
- `tutorial.fail` — 噢小心！看前面
- `tutorial.step1` — 喂，注意前面呀。
- `tutorial.step1_hint_on_turtle` — SHIFT可以换我来！
- `tutorial.step2` — 他好像给我们施加了魔法。
- `tutorial.step3` — 我们需要来回切换才能避免失控！
- `tutorial.step4` — 失控会怎样？ ↵ 好像会让我们掉水里！

## B. 清理前不存在、后来新增的 key（我写的）

### credits
- `credits.body` — 待定
- `credits.title` — 制作人员名单

### intro
- `intro.dock_1` — 啊，我咋变成龟壳了？！
- `intro.dock_2` — 啊，我咋感觉视角到处乱窜呢？
- `intro.dock_3` — 应该是那家伙干的！
- `intro.dock_4` — 追上他！

### menu
- `menu.credits` — 制作人员名单

## C. 需要制作人定稿的（玩家实际能看到）

| key | 清理前 | 现在 |
|---|---|---|
| hazard.high_wall | 高墙 | 毒触手 |
| hint.gate_hit | 龟壳：拱岩——按住 ↓ 潜到下面再松。 | 龟壳：水下拱门——按住 ↓ 潜过去再松。 |
| hint.wall_hit | 龟壳：高墙——我先 ↑ 跃，兔子再蹬一下。 | 龟壳：毒触手——我先 ↑ 跃，兔子再蹬一下。 |
| sleep.zap_short | 龟壳：线断了！你被拽回来了！ | 小心前面，现在帮不了你！ |
| sleep.zap_switch | 我被魔法拽回来了！ | 我被切换了！ |

## D. 死 key（代码不读取，玩家看不到，不用管）

hazard.dive_gate / hazard.low_bird / hazard.low_rock / hazard.rock_beam /
lesson.airbar / lesson.combo / lesson.reef / hud.coop_now

## E. 来自你本人指令、不算我自写

- tutorial.step1/step1_hint_on_turtle/step2/step3/step4/fail（你逐句给的版本）
- sleep.full_rabbit（你今天改成「现在的视角变成我了」）
- pause.help_title「龟壳的巧思」（CSV 里你的修改）
- menu.settings / menu.quit / menu.credits / credits.title / credits.body（今天的新菜单文案）
- intro.dock_1..4（你给的「啊，我咋变成龟壳了？！」等四句）

## F. 定稿（2026-11-23）

制作人决定：C 表第 1/2/3/5 条砍掉，第 4 条保留。

- hazard.high_wall → 空（Z3 预警只留图标/箭头）
- hint.gate_hit → 空（代码本来就未发射）
- hint.wall_hit → 空（代码本来就未发射）
- sleep.zap_switch → 空（HUD 增加“空台词不进气泡”保护）
- sleep.zap_short → 保留「小心前面，现在帮不了你！」
