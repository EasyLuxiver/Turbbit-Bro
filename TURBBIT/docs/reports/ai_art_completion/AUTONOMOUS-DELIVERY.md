# TURBBIT BRO! 自主执行交付报告（最终）

窗口：2026-11-22 03:15 → 12:00（+08:00）
模式：制作人已批准的连续执行；已在 05:25 完成全部 Block 并交付。窗口仍可在 12:00 前恢复迭代，`AUTONOMOUS-STATE` 保留完整状态。
边界：未改玩法答案/触发条件/碰撞矩形/潜水深度/难度曲线/计分模型；未导出/构建/部署/提交 Git；未修改既有测试断言。

## 1. 结论

这轮不是“再换一批占位图”，而是修掉了三个会被玩家一眼看到的问题：

1. **兔子起跳时被粘回龟壳**：`cutout_rig` 的空中锚点被 `_drive_state()` 覆盖。现在跳跃帧里兔子和壳真的分开，落水/回壳也按真实位置走。
2. **HUD 英文卡互相压住**：`UNSTABLE` 比中文“失控”宽，旧代码写死 164 px 偏移。现在按第一张卡的实际最小宽度接排，1600/1280/1920 都不重叠。
3. **开场连环画用的是白团/绿圆占位角色**：三格改为正式拆件角色；魔法师换成 ComfyUI 手绘骑毯巫师；药水改成有墨线的圆底瓶。

另外：教学第三拍红色警告文案与震动对齐；1280 下 K 跳过不再靠近右上计时卡；暂停时 HUD 隐藏；Z2/Z3 水底加了一层很淡的焦散/气泡；开场码头补了木板墨线/钉子。

## 2. 执行护栏

- 任务书：`docs/reports/ai_art_completion/AUTONOMOUS-TASKBOOK.md`
- 状态：`docs/reports/ai_art_completion/AUTONOMOUS-STATE.json`
- Stop hook：`tools/autonomous_stop_hook.py`，同时注册在项目 `.claude/settings.json` 和用户级 `~/.claude/settings.json`（因为新项目 settings 在会话中途可能不被 watcher 加载）。脚本只对当前工作目录在 `TURBBIT` 内拦截，别的项目一律放行；12:00 或 `done=true` 放行。
- 急停：项目根目录建 `AUTONOMOUS-OFF`，或把 state 的 `paused` 改为 `true`。

## 3. 改动明细

### 3.1 HUD / 菜单 / 暂停 / 结算

| 项目 | 改动 | 证据 |
|---|---|---|
| 状态卡重叠 | `_sq_turtle.position.x` 改为 `rabbit.position.x + rabbit.size.x + 10`，不再写死 164 | `autonomous_hud_en_1600.png`、`autonomous_hud_en_1280.png` |
| 卡片样式分配 | 每帧 `duplicate()` 两个 StyleBox 改为缓存 + 只在控制权变化时切换 | `hud.gd` 静态检查；`autonomous_hud_stylecheck.png` |
| 暂停层级 | 暂停时隐藏 HUD，恢复时还原；避免奶油卡穿透遮罩抢视线 | `pause_help_1.png`；`stage56` PASS |
| 教学 K 跳过 | 窄窗口下从对话右侧改为对话右下角规则；1600/1920 仍放右侧 | `tutorial-step1-1920.png` |
| 第三拍 | 文案从“现在两边都听你的了”改为真正的警告“别得意——我还会咬人 / DON'T GET COCKY - I STILL BITE.”；震动基准从 390 改回 430，不再震完永久左移 40 px | `tutorial-step3-1920.png` |
| 食物标签 | `SNACK/海藻` 从 16 px 无描边改为 17 px + 深色偏移描边，Z2 青水上也读得出 | `stone_rock2.png`、`stone_crab.png` |
| 字号/可读性 | 状态卡“失控/氧气/体力”17→18（1280 实际 13.6→14.4 px）；结算表 14/13→19/18，正文/best/try 18（1280 实际 14.4）；设置提示 20；暂停键位 19；连环画跳过 20；教学 K 跳过 18 | `autonomous_hud_en_1280b.png`、`autonomous_result_1280f.png` |
| 菜单 | 主菜单、设置、退出确认、暂停统一为文字优先；无程序矩形按钮 | `autonomous_menu_1600/1280/1920.png`、`autonomous_settings_1600/1280.png` |
| 结算 | 紧凑纸面、明细滚动区（260 px，保证 best/next 不被折叠）、底部固定按钮；明细表居中，表头/正文 19/18，正文与 best/try/提示实际 14.4 px（1280） | `autonomous_result_1600f.png`、`autonomous_result_1280f.png`；`stage65` PASS |

### 3.2 角色动画

- **跳跃锚点修复**：`sync_positions()` 算出的空中目标现在存进 `rabbit_anchor`；`_drive_state()` 只在这个锚点上加呼吸/落地压缩，不再写回 `rabbit_base`。证据：`screenshots/anim_real/jump_00/03/07/10/13.png`。
- **BRO OLLIE 二段姿态**：`rabbit_controller.launch()` 在 `kick_velocity != 0` 时置 `combo_kick=true`；拆件动画用背压、双臂后拉、更紧的收腿和 -9° 根骨倾斜。物理/判定不变。证据：`screenshots/ai_art_completion/ollie_pose_compare.png`。
- **水下阴影**：按深度淡出；完全水下不再画水面椭圆。证据：`screenshots/phase-m_rock_block.png`。
- **切换反馈**：HUD 金框/亮底/1.16 回弹 + 角色周围金色四角星；无黄色整圈。旧 GIF 仍在 `screenshots/ai_art_completion/switch_a.gif`、`switch_b.gif`。

### 3.3 开场 / 连环画 / 教学

- 开场分镜码头：甲板改为逐块木板 + 深棕墨线 + 钉子 + 栏杆墨线；接触阴影用真实接触点。证据：`screenshots/ai_art_completion/intro_03.png`。
- 三格连环画：角色从程序白团/绿圆换成正式拆件 rig；第三格魔法师换成 ComfyUI 巫师；药水改为圆底瓶 + 墨线。证据：`docs/reports/longrun/feel11/opening-1/2/3.png`。
- 甜品摊桌面/蛋糕/冰淇淋/杯子补了墨线，和角色/巫师同一套线条。

### 3.4 水面 / 景深

- 保留高分辨率连续水线 `z1/z2/z3_waterline.png` + 水纹理本身；不硬上 Shader UV 流动，避免把水纹扭成塑料。
- 新增 `_draw_deep_water_fx`：只对 Z2/Z3 生效，低透明度焦散线、气泡、水面短线；Z1 继续用它原有的 `_draw_z1_water_fx`。证据：`autonomous_z2_waterfx.png`、`autonomous_z3_waterfx.png`。
- Z2 建筑倒影仍保持删除；浮木前青色提示/箭头仍不出现。

### 3.5 障碍

- HIGH_WALL：ComfyUI 毒触手 + 毒气泡，判定仍为楣 86/16/30、身 236/250/30。
- SURFACE_ROCK：ComfyUI 河豚；DIVE_GATE：巨蚌/船闸；LOW_BEAM：木梁 + ComfyUI 蟹；Z2 鳗鱼保留。
- 鲸尾/鳄鱼/鳗鱼嘴：**DEFERRED**。鲸尾尝试产出的是整条跃出水面的鲸，不是可塞进高墙双判定带的尾段；没有合适触发点，不硬塞。证据图保留在 `art_source/scene/generated/whale_tail_raw.png`，未接入。

## 4. ComfyUI 记录（本轮新增）

工作流：Anima base + Qwen CLIP/VAE + cartoony 0.75 / outlined 0.45；`er_sde`/`simple`/30 steps/cfg 4。

| 资产 | seed | 尺寸 | 结果 | 接入 |
|---|---:|---:|---|---|
| `comic_magician.png` | 720720 | 1024² → 裁 509×792 | 骑毯巫师，白底抠除 | **使用**：连环画第三格 |
| `whale_tail_raw.png` | 620620 | 1024² | 整条跃鲸，不是尾段 | **未用**：不适合 HIGH_WALL 双判定带 |
| `hud_card_retry.png` | 520520 | 1024×512 | 白卡，无纸纹 | **未用** |
| `hud_card_retry2.png` | 520521 | 1024×512 | 奶油纸卡，较干净 | **未用**：会丢掉 HUD 当前金框激活态 |
| `rage_bar_retry.png` | 520522 | 1024×256 | 奶油纸空槽，边角太厚 | **未用**：108×18 下会变成小方框 |

早期已接入的 420401–420404（河豚/巨蚌/蟹/对话框）与 320303（空格键）保持不变。

## 5. 验证

先看总览图：`docs/reports/ai_art_completion/CONTACT-SHEET.png`（16 格：菜单、HUD、三区、教学、开场、连环画、结算、暂停、跳跃、OLLIE、蟹/鳗鱼）。

| 项目 | 结果 | 证据 |
|---|---|---|
| 编辑器导入/解析 | **0 SCRIPT ERROR / 0 Parse Error** | `screenshots/ai_art_completion/error_scan_final3.log` |
| 三区 FPS（1600×900） | **165 / 165 / 165** | `screenshots/ai_art_completion/fps_autonomous2.log` |
| 三区 FPS（1920×1080 / 1280×720） | **165 / 165 / 165** 各分辨率 | `screenshots/ai_art_completion/fps_resolutions.log` |
| 主菜单 180 s soak | 165.0–166.0 FPS，无掉帧 | `screenshots/ai_art_completion/menu_soak_autonomous.log` |
| 三分辨率 | 1600×900 / 1920×1080 / 1280×720 均截 | `screenshots/final_z1/z2/z3_*.png` |
| HUD 布局 | PASS | `stage4_hud_layout` |
| HUD 优先级 | PASS（反馈 0.74 s / 提示 2.19 s / 预警 2.99 s） | `stage4_hud_priority` |
| 教学流程 | PASS | `stage13_tutorial_flow` |
| 暂停帮助 | PASS（1600/1280） | `stage56_pause_help` |
| 结算计分 | PASS | `stage65_result_score` |
| 字号门槛 | 1280 下 HUD 状态字/结算正文/best/try 均 14.4 px | `stage4_hud_score` 的 min-font 检查 PASS |
| 主菜单交互 | 15/15 PASS | `menu_v2_probe` |
| 全赛道自动驾驶 | 两局都跑到 Z1–Z3，37 组计分、5 次事故、无 SCRIPT ERROR；旧 `stage3` 断言仍 FAIL | `fullrun_autonomous1.log`、`fullrun_autonomous2.log` |
| best.json | 回到 `296.63 / 0 / -1 / 54 / 2` | `best.before-autonomous.json` |
| Git/导出 | 未提交、未导出 | — |

> `stage3_playtest` 的 FAIL 是 `TEST_STATUS: STALE_ASSERTION (pre-score-result screen)`：它仍在读旧结算页字段/阈值，实际比赛已经跑完三区。没有改测试来“通过”。
>
> 另跑了旧 `tools/run_regressions.sh`：`stage0/1/3_selftest`、`stage4_bilingual`、`stage4_flow`、`stage4_metrics` 仍 FAIL（老菜单按钮/旧 HUD 名称/旧密度阈值），`stage4_gear_ab` 300 s 超时；这些日志里没有 SCRIPT ERROR。`stage4_hud_score` 也仍 FAIL（旧 CONTROL/加速文案/结算断言），但它点名的 1280 下状态字和结算字现在都过 14 px 门槛（14.4 px）。没有改测试来“通过”。

## 6. 未完成 / 有保留

- 鲸尾、鳄鱼、鳗鱼嘴未接入（P2；理由见 2.5）。
- 水面 Shader UV 流动、三层独立白色水层 **DEFERRED**；当前保留连续水线 + 水纹理 + 很淡的深水层。
- 角色仍是 rig 程序动画，不是画师手绘序列帧；BRO OLLIE 已有独立姿态，但二段跳的完整手绘帧没有。
- Z2 长赛段背景仍是制作人 `背景.png` 三份平铺；模块化/前景变化未做，避免改背景原图。
- HUD 小卡/失控条的 ComfyUI 底材仍未通过质量门槛；保留稳定奶油卡。
- `stage3_playtest` 与部分旧文案断言 FAIL，属于既有测试与新结算页/新文案不一致；未改测试。
- `stage4_solution_audit` 在本轮机器上出现 `previously freed` 崩溃；本轮改动是视觉/UI，未触碰其判定路径，未把它计入 PASS。

## 7. 制作人验收建议

1. 先看 `screenshots/final_z1/z2/z3_1600x900.png` 和三分辨率版本，确认 HUD/水面/障碍同族。
2. 看 `docs/reports/longrun/feel11/opening-1/2/3.png`，确认连环画角色/巫师/药水是否达到可交付线。
3. 看 `screenshots/anim_real/jump_03/07/10.png`，确认兔子起跳真的离壳、落水/回壳不瞬移。
4. 看 `screenshots/ollie_pose_compare.png`，确认 BRO OLLIE 二段姿态与普通跳区分。
5. 如果这版可接受，再决定是否投入鲸尾/鳄鱼/手绘序列帧；不建议在没有新触发点的情况下硬塞。
