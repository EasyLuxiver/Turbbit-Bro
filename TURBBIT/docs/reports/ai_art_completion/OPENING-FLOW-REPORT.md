# 开场流程与过渡报告（2026-11-21 · 第二轮）

## 流程

1. 开场漫画 3 格（ComfyUI 海岛背景 + 纸面框）→ 压黑 0.42 s。
2. 主菜单：同色 0.38 s 淡入；面板/按钮纸面；标题书法体。
3. 点击开始：按钮 `ui_confirm`；菜单 0.38 s 淡出到黑。
4. 开场分镜（`intro.tscn`，真实 race 场景）：
   - 黑缝打开，0.9 s 紫色药水闪光/液滴（衔接漫画最后一格）；
   - 镜头从右往左 1.8 s；
   - 乌龟蓄力/跃起（`turtle_leap` + `splash_big_02`）；
   - 兔子小碎步/起跳/落壳（`rabbit_jump_01` + `rabbit_land`）；
   - 末尾 0.45 s 淡出到黑。
5. 教学：0.38 s 从黑淡入（只在 `intro_played=true` 时）。
6. 正式 race：沿用既有 `race_fade_in` 从黑淡入。

## 5 次冷启动

| 运行 | 退出 | SFX | 分镜完成 | 脚本/着色器错误 |
|---|---|---|---|---|
| 1 | 0 | 5 | yes | 0 |
| 2 | 0 | 5 | yes | 0 |
| 3 | 0 | 5 | yes | 0 |
| 4 | 0 | 5 | yes | 0 |
| 5 | 0 | 5 | yes | 0 |

日志：`screenshots/ai_art_completion/intro_run1..5.log`。
每次 SFX：`ui_confirm` → `turtle_leap` → `splash_big_02` → `rabbit_jump_01` → `rabbit_land`。

## 证据

- 分镜连续帧/GIF：`screenshots/ai_art_completion/intro_contact.png`、`intro_loop.gif`
- 主菜单淡入：`menu_fade.gif`
- 教学页：`screenshots/ai_art_completion/tutorial.png`
- 关键帧：`intro_00..05.png`

## 仍保留

- 分镜里的码头是 `intro_overlay.gd` 的程序木架，不是美术资产；作为过渡演出可用，最终质感可交美术。
- 没有屏幕录像；本轮证据是连续帧 GIF + 5 次运行日志，不冒充真人试玩。
