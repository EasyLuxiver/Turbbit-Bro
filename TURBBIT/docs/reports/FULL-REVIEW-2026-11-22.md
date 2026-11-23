# TURBBIT 全程初审（2026-11-22）

方法：读流程/控制器/HUD/关卡数据 + 头less 合约测试 + 窗口化绘制探针 + 浏览器 smoke（旧构建）。
按省流量规则，本轮没有打开任何截图或 GIF；画面结论均来自代码、数值和像素统计。

## 先说结论

整体流程能跑通，性能也稳（1600×900 实测 min/avg/med 165 FPS，vsync 顶满）。
真正需要先处理的是五件事：**波浪僵硬、帮助文案与真实机制不一致、失败页 R 提示不生效、首局计时/计分口径、启动重复前置流程**。
其余是节奏、音频和可读性的二级问题。

---

## P0 / P1 发现

### 1. 波浪仍然僵硬（制作人本轮指定）

现状不是“真波浪”，而是**固定浪形整体平移**：

- `race.gd:5502 _wave_offset` 只取 `波浪.png` 的两个固定采样（波长约 520/330 px），加一个时间相位；浪形本身不变，没有色散/陡化/破碎。
- 水面体用 `race.gd:5516` 的 128 条竖切片绘制；1600 px 宽 = 每片 12.5 px，移动时边缘容易呈折线。
- 泡沫是 `race.gd:5575` 的 14 个独立小圆，按 24 px/s 漂；高光是 `race.gd:5619` 的 9 条直线，按 22–43 px/s 走。**浪线约 83–90 px/s、泡沫 24 px/s、高光 22–43 px/s，三个速度互不相干**，所以看起来像三张图各自在滑。
- 没有坡度/浪峰驱动的泡沫，没有乌龟尾迹对水面的扰动，没有障碍入水的局部浪。

建议路线（保手绘、不换写实）：

1. 浪面改成 3 个方向/波长/速度不同的分量叠加（长涌 + 中浪 + 碎浪），算高度和坡度；浪线用 4 px 步长或 shader，不再 128 条大切片。
2. 泡沫由坡度/浪峰驱动：`alpha = smoothstep(slope_threshold, 1, slope)`，只在浪头和白冠出现；岸边/障碍接触另加泡沫环。
3. 水体纹理保留手绘，shader 只做 2–4 px 的 UV 扰动 + 两层随浪相位滚动的高光；不要 PBR 法线。
4. 局部交互用 24 节点弹簧链：乌龟速度、起跳/落水、障碍撞击给冲量；只影响水面附近，不做全屏流体模拟。

GitHub 调研（只推荐，不安装）：

| 仓库 | License | Stars | 最近更新 | 适配点 |
|---|---|---:|---|---|
| [GrhythmO/2D-water-effect-shader](https://github.com/GrhythmO/2D-water-effect-shader) | CC0-1.0 | 6 | 2021-10 | **横版侧视 2D 水面 shader**，最接近我们的用法；老但 GLSL 可移植 |
| [HackTrout/2DDynamicWater](https://github.com/HackTrout/2DDynamicWater) | MIT | 30 | 2021-01 | 2D 弹簧链动态水，借“传播/冲量”算法 |
| [jess-hammer/2d-pixel-water-shader-godot](https://github.com/jess-hammer/2d-pixel-water-shader-godot) | MIT | 128 | 2025-04 | Godot 4.4，噪声水纹理/尾迹；像素风，借纹理与 trail 思路 |
| [Zolibot/2d_Simple_Water_Shader_Godot](https://github.com/Zolibot/2d_Simple_Water_Shader_Godot) | MIT | 2 | 2022-01 | 卡通极简 2D 水，代码短 |
| [IINinja/Godot-Shader-Water-2D](https://github.com/IINinja/Godot-Shader-Water-2D) | MIT | 3 | 2021-05 | 2D 水，按纹理可卡通化，附视频教程 |
| [taillight-games/godot-4-pixelated-water-shader](https://github.com/taillight-games/godot-4-pixelated-water-shader) | MIT | 53 | 2026-04 | 3D 海面 quad；只借顶点浪/泡沫遮罩思路 |

拒绝：`godot-extended-libraries/godot-realistic-water`（License NOASSERTION）、`CBerry22/Godot-Water-Ripple-Simulation-Shader`、`Maxwell-SS/Godot-2D-Reactive-Water`、`kvbc/godot-2d-dynamic-water`（无 License）。

推荐组合：**GrhythmO 的侧视结构 + HackTrout 的弹簧传播 + jess-hammer 的纹理/尾迹**，全部手写进现有绘制层，不引入新插件。

### 2. 帮助文案在讲一个已经停用的机制

- `pause.help_page_4`（`locale.gd:573`）说“哪边你不管，哪边就会发飘；切回来我就稳了”。
- 实际 `race.gd:1473-1475` 每帧把 `rabbit.drift`/`turtle.drift` 清零，`bro_brain.tick()` 没有任何调用；HUD 的神游条因此永远隐藏。
- 现在真正惩罚“晾着不管”的是 `_tick_sleep` 的走神/漏电（`race.gd:4854+`），不是“发飘”。
- 结论：帮助页和 HUD 仍在描述已删除的系统，玩家会按错误提示理解规则。建议把帮助页改成“不管的那边会走神，满了会漏电把你电回去”，并删掉 drift 残留。

### 3. 失败页写着 R 重开，但 R 不生效

- `locale.gd:776`：`fail.hint` = “R / ENTER 再来一次 · M 回主菜单”。
- `game_manager.gd:169-173` 的 R 只在 `RUNNING / PAUSED / RESULT` 生效，**不包含 FAILED**。
- `fail.gd:148-153` 只处理 ENTER。
- 玩家在失败页按 R 没反应，和屏幕提示直接矛盾。改一行即可（把 FAILED 加进 R 的条件，或改提示）。

### 4. 首局的计时/计分是从教学开始算的（口径要确认）

- `tutorial.gd:44` 把 `GameManager.state` 设为 `RUNNING`；`GameManager._process`（`game_manager.gd:130-132`）只要 RUNNING 就累加 `race_time`。
- 教学结束 `_resume_race_now`（`tutorial.gd:333-357`）**不重置** `race_time`、`accident_count`、`score_log`、`clean_pass_count`，也不重载关卡。
- 所以首次完整流程的结算时间、分数、事故数包含教学段的操作；后续重开不含教学，两个“一局”的口径不同。
- 如果设计就是“教学是正式第一局的前 60–90 秒”，这没问题，但需要在结算/纪录文案里说清；否则应在交接时重置计时和计数。

### 5. 每次启动都会重新看漫画 + 分镜 + 教学

- `story_seen` / `intro_played` / `tutorial_done` 只存在内存（`game_manager.gd:42-45`），没有写盘；`Locale` 只保存语言/全屏，`best.json` 只保存纪录。
- 结果：每次重新打开游戏都要再走 3 格漫画（自动 6 s/格）+ 菜单 + 约 7 s 分镜 + 60–90 s 教学，约 90–120 s 才能再次比赛。
- 对 jam 作品这是很高的重复成本。建议至少持久化这三个标记，并在菜单提供“跳过已看内容”。

---

## P2 / 观察

### 6. 教学失败会永久跳过教学（本次会话）

`finish_failure` → 失败页；失败页“再来一次”调 `GameManager.start_race()`（`fail.gd:125-128`），而 `start_race` 会设 `tutorial_done = true`（`game_manager.gd:202-209`）。如果这是有意的“失败即跳过”，可以保留；否则教学失败应重开教学。

### 7. 没有 BGM / 环境声

`assets/audio/` 只有 18 个事件音效（jump/hit/splash/shark/oxygen/ui…），`AudioManager` 只做 SFX 池，没有音乐或海浪环境层。水面主题的游戏在两次事件之间是安静的，建议至少加一条海浪 ambience + 一条菜单/比赛 BGM。

### 8. 近距离连招偏紧（数据）

按各区基速算组与组之间的净空：

- Z1 `rock3 → birdC`：220 px = **1.00 s**（跳完立刻要趴）
- Z1 `birdC → wall1`：390 px = **1.77 s**（趴完立刻跃+蹬）
- Z3 `wall3 → beam7`：454 px = **1.75 s**
- Z3 `shark9 → bird8`：513 px = **1.97 s**
- Z3 `bird9 → rock12`：430 px = **1.65 s**

这些在 0.35 s SHIFT 锁 + 一次换人的前提下容错很小。建议要么各加 100–200 px，要么在这些组合前给一个更明显的“下一拍”视觉提示；先让真人试玩再定。

### 9. 鲨群公平性探针仍有一项失败

`stage42_shark_fairness` 的 `early_leader_0_hits` / `wrong_fat_hits` 失败：日志里鲨鱼预警 1.06 s 后命中，尽管 `leader_leaped=true`。`stage78_shark_contract` 是通过的，所以不是全面崩，但“早跳仍被老大咬”这条值得人工复核。

### 10. 测试旗标会被 `start_race()` 清掉，best.json 有污染风险

`stage75_full_match` 等测试在调 `start_race()` 前设 `GameManager.test_no_best = true`，但 `start_race()` 内部又设 `test_no_best = false`（`game_manager.gd:207`）。测试若跑到终点，`finalize_run` 会写 `user://best.json`。这和之前记录的“探针写脏 best.json”是同一类问题；建议 `start_race` 不要无条件清测试旗标，或测试在 start_race 之后再设。

### 11. 菜单首项叫“找回我的兄弟”，不是“开始”

`locale.gd:222-224`：`FIND MY BRO / TUNE UP / LEAVE IT`。主题上成立，但第一次打开的人不一定知道第一项就是开始比赛；主菜单也没有按键提示（只有设置页有）。建议加一个很小的“START”副标或底部按键提示，不破坏现在的文字菜单。

### 12. 导出/Web 资源加载需要一次现行构建验证

代码大量使用 `Image.load_from_file(ProjectSettings.globalize_path("res://..."))`（`race.gd:10514`、`cutout_rig.gd:209`）和 `AudioStreamWAV.load_from_file`（`audio_manager.gd:19-27`）。桌面没问题；Godot 文档对 Web 的 `Image.load_from_file` 有平台限制，旧 Web 构建 smoke 能进比赛但日志里没有 `AUDIO streams=18`。建议用当前源码重新导出一版 Web，确认角色/背景/音效都在，再谈发布。

### 13. HUD 信息量偏大（非 bug）

左上控制权 + 两张角色卡 + 风险条/神游条/睡眠条，右上时间/区域/进度，左下食物，底部提示 + 键帽，兔子头顶氧气气泡。1280×720 的布局/对比度测试是通过的，但正常游玩时同时可读的信息很多；可以考虑在无风险时隐藏风险/神游行，把底部提示合并成一条。

---

## 已确认没问题的部分

- 1600×900 稳态 165 FPS（vsync 顶满）。
- `stage4_hud_layout`、`stage4_hud_contrast`、`stage4_hud_priority` 通过。
- `stage78_shark_contract`、`stage63_shark_three_beat`、`stage68_stamina_oxygen`、`stage69_stamina_hud`、`stage77_stamina_sleep_contract` 通过。
- 本轮前面修的开场连续性、换人跳跃、阴影、水线、切换高亮、触手和待机动画探针均通过。
- 旧 Web 构建在 Edge headless 下能加载到比赛，无 pageerror。

## 需要制作人定的口径

1. 教学算不算正式一局的时间/分数/事故？重置还是保留？
2. 漫画/分镜/教学要不要持久化“已看”，避免每次启动重播？
3. 波浪走“shader 多层 + 局部弹簧”这条混合路线，还是先只做 shader 层？
4. 上面 5 组近距离连招，是保留挑战还是各放宽 100–200 px？
5. 音频下一步做 BGM + 海浪 ambience，还是先只补环境声？
