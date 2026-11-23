# TURBBIT 第二轮修正交付（2026-11-22）

## 水面

- 浪幅调小：长涌 20→10 px、中浪 8→4 px、碎浪 2.6→1.4 px；不再“晕”。
- 视觉水线整体上移 8 px（判定仍是 `SURFACE_Y=300`，只改画法）：`WATER_DRAW_Y=292`。
- 保留连续网格 + 手绘泡沫带；泡沫 alpha 仍按浪高/坡度打碎。
- 1600×900 稳定 165 FPS；`stage80` 水域像素差 Z1=11.25、Z3=19.24。

## 章鱼 / 河蚌

- 章鱼只剩 **一根** 主触手，从屏幕下缘伸入；删掉第二根和左侧连接触手。
- 墙楣恢复为 **带毒气泡**（`poison_bubble`），不再是触手尖。
- 巨蚌不再叠通用硬椭圆：改三层软接触影 + 水线泡沫弧；Z2 船闸也先换巨蚌贴图，避免“小木车/闸板”像贴纸。
- `stage80`：`OCTOPUS_WINDOW_PURPLE 6.6%`（窗口基本干净），下半屏触手 9.6%。

## 游戏内贴图替换

已接入：

- 河豚（SURFACE_ROCK）— 已有
- 巨蚌（DIVE_GATE，含 Z2 sluice_gate）— 已有
- 章鱼触手 + 毒气泡（HIGH_WALL）— 已有
- 蟹钳（LOW_BEAM）— 新 `obstacle_crab_claw_cut.png`
- 货箱（dock_crate / drift_crate）— 新 `obstacle_drift_crate_cut.png`
- Z2 货网（cargo_net）— 新 `obstacle_cargo_net_cut.png`，只换网体，绞盘/吊索保留

尚未换：海鸥/鲨鱼（S2/K5 仍是底稿，需要后续动画接入）。

## 切换提示

- 当前角色：三圈淡金光晕 + 脚底双环（外环粗、脉冲）+ 头顶下指金色箭头（上下浮动）。
- HUD 保持原样，没有再加信息。

## K 跳过

- 教学 K 按钮：字体 18→22、尺寸 150×44、加白描边；位置保持对话框右上。
- 开场分镜 K 提示：字体 18→22、加描边，右上角。

## 连续下潜卡顿

- `_wave_impulse` 140 ms 内同位置合并，避免每次按键新建波源。
- `turtle_dive` / `turtle_surface` 音效 180 ms 内只播一次。
- `stage82_dive_spam`（窗口化，8 s 连按 ↓）：`spam_fps=84.0`、`max_frame_ms=18.5`，无 40 ms 以上卡顿。

## 解析报错

- `stage4_snack_zones.gd` 的 `v_boost` / `warning_design` 显式 `float`，消除类型推断错误。
- `--editor --headless --quit` 全项目扫描后，不再出现 `Could not find level_data.gd` / parse error。
- 之前的报错是脚本解析失败后带出的依赖缺失；类型修好后消失。

## UI

- **已回退**到制作人测试时的状态：HUD 卡片、面板、失控条都恢复原样。
- V2 边框试装后制作人判定“太丑”，已撤掉；候选 sheet 与素材保留在 `art_source/ui/generated/borders/` 供以后参考。
- 空条框 `ui_bar_empty_cut.png` 已生成，未接 UI。
- 边框候选（无木角）已生成 4 版：
  - [BORDER-CANDIDATES-2026-11-22.png](docs/reports/ai_art_completion/BORDER-CANDIDATES-2026-11-22.png)
  - V1 细墨线 / V2 粗双线墨框 / V3 纸边毛边 / V4 软笔圆角
  - 原图在 `art_source/ui/generated/borders/`
- 空条框已生成并保留：`art_source/ui/generated/ui_bar_empty_cut.png`（内部透明，后续填色用）；当前 UI 未接。

## 关于“水体上要不要加波浪线条”

我的意见：**要，但不要规则重复的程序线**。
建议只加 2–3 层稀疏、断续、宽度/透明度不一的“手绘水纹”，并让它们跟着浪形/视差走；最好直接把现有手绘水体纹理做轻微 UV 扰动，而不是再画一套等高线。规则线会立刻回到“程序生成”的感觉。

## 验证

`stage80`、`stage81`、`stage50`、`stage34`、`stage79b`、`stage71`、`stage4_hud_layout`、`stage4_hud_contrast`、`stage82` 均通过；1600×900 FPS 165。
