# 字体与音效报告（2026-11-21 · 第二轮）

## 字体

- 名称：犬仓丘丸 GuruQiuWan；版本 2.001；版权 `Copyright © 2026 Gurufont.@Josam_Yau`。
- 授权：**PASS**。制作人确认 Apache License 2.0；已保存 `assets/fonts/LICENSE-Apache-2.0.txt` 与 `assets/fonts/NOTICE-GuruQiuWan.txt`；原字体文件未修改。
- 字形：原字体 50,169 cmap，常用汉字全覆盖；缺 ⏸⏹；←→↑↓◀▶ 有。
- 子集：`GuruQiuWan-subset.ttf`，1590 字形 / 0.87MB，覆盖全部 `.gd` 文本字符；作为**标题字体**。
- 正文/HUD：默认干净字体；避免书法体数字/正文难读。
- 实测：`menu_zh.png`、`pause_zh.png`、`result_zh.png`；无缺字方框。

## 音效清单（18 个，48kHz mono 16bit，总 1.25MB，无削波）

| 文件 | 时长 | peak | rms | 用途 | 状态 |
|---|---|---|---|---|---|
| ui_confirm.wav | 0.49 | 0.66 | 0.147 | 菜单确认/暂停 | 已接 |
| rabbit_jump_01.wav | 0.43 | 0.83 | 0.174 | 兔子跳跃 | 已接 |
| rabbit_jump_02.wav | 0.39 | 0.83 | 0.076 | 兔子跳跃备选 | 未接 |
| rabbit_land.wav | 0.59 | 0.83 | 0.137 | 落壳 | 已接 |
| turtle_leap.wav | 0.82 | 0.65 | 0.157 | 乌龟跃起 | 已接（分镜/输入） |
| turtle_dive.wav | 0.74 | 0.65 | 0.162 | 下潜 | 已接（diving 变化） |
| turtle_surface.wav | 0.78 | 0.65 | 0.109 | 出水 | 代码已接，日志未覆盖 |
| splash_big_01.wav | 0.72 | 0.60 | 0.050 | 水花备选 | 未接（偏轻） |
| splash_big_02.wav | 1.28 | 0.85 | 0.195 | 水花/落水 | 已接 |
| hit_soft_01.wav | 0.48 | 0.87 | 0.142 | 兔子轻撞 | 已接 hitstop |
| hit_soft_02.wav | 0.50 | 0.87 | 0.149 | 反馈 hit | 已接，120ms 去重 |
| hit_hard.wav | 0.94 | 0.87 | 0.142 | 乌龟重撞/失败 | 已接 |
| shark_tell.wav | 1.90 | 0.87 | 0.185 | 鲨鱼预警 | 已接 |
| shark_bite.wav | 0.99 | 0.87 | 0.150 | 鲨鱼咬 | 已接 |
| catch.wav | 0.39 | 0.65 | 0.142 | 救援接住 | 已接 |
| oxygen_low.wav | 0.44 | 0.65 | 0.182 | 氧气低 | 已接 |
| finish.wav | 1.42 | 0.48 | 0.118 | 结算 | 代码已接，日志未覆盖 |
| shift.wav | 0.31 | 0.65 | 0.138 | 换人 | **未接**（旧测试要求 SHIFT 静音） |

## 事件覆盖证据

| 日志 | SFX |
|---|---|
| `intro_run1..5.log` | ui_confirm、turtle_leap、splash_big_02、rabbit_jump_01、rabbit_land |
| `audio_stage21_shark_pack.log` | shark_tell、shark_bite、hit_soft/hard、ui_confirm |
| `audio_stage70_collision_matrix.log` | hit_soft/hard、turtle_dive |
| `audio_stage17_oxygen_closure.log` | catch、oxygen_low、hit、rabbit_land |
| `audio_stage29_dive_handoff.log` | catch、oxygen_low、jump/land/splash（压力测试） |
| `audio_collision_after_guard.log` | 去重后无 hit_soft_02 叠加 |

## 播放器与生命周期

- `AudioManager` autoload：10 个池化 AudioStreamPlayer，18 个流；同一 id 50ms 内不重复。
- 暂停：`set_paused(true)` 停止所有，只允许 `ui_*`；恢复时 `set_paused(false)`，不续播旧尾巴。
- 场景切换：`go_to_menu`/`finish_race`/`finish_failure` 调 `stop_all()`；`start_race` 不切断菜单确认。
- 未验证：`finish` 与 `turtle_surface` 的实际触发日志；真人听感/长时间叠加。
