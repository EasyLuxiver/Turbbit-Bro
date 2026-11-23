# 新叙事：魔法药水事故与兄弟追逐

## 1. 故事与启动流程

龟兔赛跑之后，TUBO 和 BITT 成了明星搭档。两人在海边度假吃甜点时，一位魔法师乘飞毯掠过，掉落的魔法药水砸中他们：BITT 的意识被锁进背甲，身体还在；TUBO 的意识可以在两个身体之间切换。兔子带上龟壳，控制两个身体去追飞毯。

**启动顺序**：一打开游戏就是三格连环画（主场景 `opening_comic.tscn`）→ 播完/按 K 跳过 → 主菜单（主菜单画面接住药水砸中的瞬间）→ 开始追逐。

机制不变：兔子身体失控 16 秒，乌龟身体（借来的）10 秒。

## 2. 主菜单最终文案

- 标题：TURBBIT BRO!
- 钩子：我的兄弟去哪了？！
- 副标题：一个脑子，两具身体，还有一个暴躁的龟壳。
- 开始按钮：开始追逐
- 背景：去掉夜晚海面，改为纸色底；左下角只留药水砸中的小现场（龟壳/碎瓶/光环）。

## 3. 开场三格漫画（中文 / English）

每格 6 秒自动推进，任意键下一格，K 跳过；到主菜单为止，不画砸中结果。

1. 旁白：那场龟兔赛跑之后，他们成了最好的朋友，也成了明星搭档！ / AFTER THAT RACE, THEY BECAME BEST FRIENDS - AND A FAMOUS DUO!
2. 兔子：难得来海边，今天我要吃个够！ / 乌龟：你能不能慢点吃？ / TUBO: BEACH DAY! I'M EATING EVERYTHING! / BITT: CAN YOU SLOW DOWN?
3. 兔子：嗯？天上掉下来什么东西？ / 乌龟：等等，那是什么？！ / TUBO: HUH? WHAT'S FALLING UP THERE? / BITT: WAIT - WHAT IS THAT?!

画面：赛后击掌的龟兔、海边甜品桌（蛋糕/冰淇淋/饮料）、魔法师乘飞毯掠过、药水瓶落向龟兔（尚未砸中）。

## 4. 修改的本地化键

- 主菜单：`menu.subtitle`、`menu.tagline`、`menu.start_game`、`menu.start`、`opening.subtitle`、`opening.ready`
- 漫画：`comic.1.narr`、`comic.2.combo`、`comic.3.combo`
- 教学：`tutorial.title`、`tutorial.step1`–`step4`、`tutorial.outro`、`tutorial.done`
- 比赛中：`world.finish_cousin`、`world.finish_cheer`、`cousin.bonk_hint`、`sleep.full_rabbit`、`sleep.full_turtle`、`sleep.telegraph_rabbit`、`sleep.telegraph_turtle`、`sleep.zap_short`、`feedback.od_end`
- 暂停帮助：`pause.help_page_1`、`pause.help_page_4`
- 结算：`result.title`、`result.chase_result`、`result.sync`、`result.time`、`result.cousin_S/A/B/C/D`

## 5. 旧故事文本清理

已删除且确认无引用的键：

`comic.1.rabbit`、`comic.2.rabbit`、`comic.2.turtle`、`comic.3.cousin`、`comic.3.narr`、`comic.4.cousin`、`comic.4.bros`、`comic.5.bros`、`comic.5.combo`、`comic.6.narr`、`comic.6.rabbit`、`comic.6.combo`、`comic.7.cousin`、`comic.7.narr`、`comic.7.combo`

替换的旧叙事：

- 大表哥训练 / 能量蛋糕 / 兄弟默契训练 / 训练结束领解药 → 魔法药水事故 / 龟壳里的 BITT / 追逐飞毯
- 主菜单“开始游戏” → “开始追逐”
- 结算“训练结束” → “这趟追到哪了？”；“比赛时间” → “追逐时间”
- 大表哥结算台词 → 龟壳台词
- 终点大表哥与解药 → 远处飞毯 + 龟壳提示
- 教学头像：大表哥 → 龟壳里的 BITT
- 暂停页失控说明：加入 16 秒 / 10 秒与“借来的身体”

## 6. 中英核对

- `stage4_bilingual` PASS：菜单、设置、结果页双语切换。
- 新增漫画/教学/结算键均含 `zh`、`en`；漫画双人台词用 `\n` 分两行。
- 英文结果标签：`CHASE TIME`、`OBSTACLES CLEARED`、`HOW FAR DID WE GET?`。

## 7. 修改文件

- `project.godot`（主场景改为 `opening_comic.tscn`）
- `scripts/autoload/locale.gd`
- `scripts/ui/opening_comic.gd`
- `scripts/menu.gd`
- `scripts/test/tutorial.gd`
- `scripts/result.gd`
- `scripts/race.gd`（仅终点表现与提示，不改机制）
- 测试期望：`stage4_bilingual.gd`、`stage4_flow.gd`、`stage4_menu_input.gd`、`stage4_hud_score.gd`、`stage3_playtest.gd`、`stage22_coupling.gd`、`stage11_story_flow.gd`、`stage13_tutorial_flow.gd`、`stage65_result_score.gd`

## 8. 截图

- 启动即漫画：`screenshots/boot_comic.png`
- 漫画 3 格：`docs/reports/longrun/feel11/opening-1.png`、`opening-2.png`、`opening-3.png`
- 漫画后主菜单（含砸中光环）：`screenshots/menu_magic3.png`、`screenshots/boot_menu.png`
- 教学：`docs/reports/longrun/feel11/tutorial-step1.png`、`tutorial-step2.png`、`tutorial-step3.png`、`tutorial-fail.png`
- 终点：`screenshots/finish_magic.png`
- 结算：`screenshots/result_magic4.png`（标题「有没有追到？」+「还没追到」+ 默契度 S/A/B/C/D）

## 9. 运行与回归

- 主场景实测：启动直接进入三格漫画；K 跳过后进入主菜单。
- `stage11_story_flow` 5/5 PASS：漫画 → 主菜单 → 教学 → 比赛 → 重开跳过故事。
- `stage4_flow` PASS；`stage4_bilingual` PASS；`stage13_tutorial_flow` PASS（窗口化）；`stage65_result_score` PASS；`stage3_selftest` PASS。
- `stage22_coupling`：叙事钩子检查通过；`failed_log_destroys_once`、`long_gate_no_left_snap` 仍是旧碰撞/长门问题，本轮未改相关代码。
- `stage4_menu_input`：叙事菜单标签通过；仍剩暂停 HUD 13px、结算表 15px 的旧字体检查。
- 教学对话框：宽度 880→660，文本列 702→500，头像 90×110→76×96，整体右移到 x=390，避开左上 HUD。
- 结算去重：删掉「飞毯就在前面」和第二行双人台词；标题改为「有没有追到？」，下面明确「还没追到——飞毯还在前面」；SABCD 只标为「默契度」，不再当成追逐结果。
- 主菜单去重：删掉额外闲置对白，只保留钩子、副标题、按钮和按键说明。
- 机制保护：未改输入/控制、TurtleController、CollisionResolver、走神数值、体力氧气、鲨鱼、关卡与评分。

## 10. 未解决与保留

- 上一轮 7 格漫画的 QC 记录仍留在 `LESSONS/REPORTS/qc/tbb-narrative-magic-cake.json`；本轮按要求改为 3 格并前置到启动，旧记录中的“七格”条件已被本轮取代，本轮以 `stage11` 与截图验证。
- `stage22_coupling` 的两条碰撞/长门测试失败与本轮叙事无关。
- 结果页内部键名仍为 `result.cousin_*`，显示文本已改为龟壳；没有改键名，避免扩大改动面。
