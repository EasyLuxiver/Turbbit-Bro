# 第三轮：Z2 走制作人背景、手绘图水、自然过场、文案/头像/按钮

日期：2026-11-21
范围：只改表现层（race.gd / hud.gd / menu.gd / locale.gd / ui_theme.gd / pause_menu.gd / bro_portrait.gd）与派生素材。
未改玩法、关卡、碰撞、数值、输入、角色能力；未写 best.json；未导出/构建/部署/Git。

## 制作人反馈 → 处理

| 反馈 | 处理 | 证据 |
|---|---|---|
| Z2 已有我给的背景，生成的与它不一样 | Z2 改用 `art_source/sheets/背景.png`（1921×358 手绘码头）。三份平铺成 `z2_dock_3x.png`，接缝落在图两端的天空缺口；视差 0.17，整条随镜头滚动。AI 日落 `z2_pano.png` 退役。 | `screenshots/ai_art_completion/z2_1600x900.png`、`contact_1920x1080.png` |
| 喜欢 Z3 图里的手绘水体，不要程序水 | 三区各从全景水面裁一张 `z*_water.png`，按透视往下拉伸，横向慢漂 + 2 px 呼吸；删除 SubViewport/`water_flow.gdshader` 的正常 race 绘制。 | `z1/z2/z3_1600x900.png` |
| 区域衔接要自然，不能像 BUG | 删除平色 teal 水洗；改成从右往左扫过的白色/暖色浪幕（上窄下宽、波形边缘、浪沫团），浪幕左侧旧区、右侧新区，硬切缝被盖住。 | `boundary_z1z2.png`、`boundary_z2z3.png`、`boundary_z1z2_approach.png`、`boundary_z2z3_approach.png` |
| 文本不要兔子/乌龟，换头像；去掉 AI 废话 | HUD 状态卡去掉名字，只留圆头像 + 失控/氧气/体力；食物行改成“头像 + 吃”和“头像↑ / 头像»”；暂停帮助、结算提示、横幅、失败台词、开场食物说明去掉角色名/长句；底部反馈仍由头像内联替换。 | `hud_text_clear.png`、`snack_text.png`、`menu_settings_text3.png`、`pause_text.png` |
| 按钮不要程序边缘；图片按钮直接用 | `UiTheme.style_button` 的 focus 改为 `StyleBoxEmpty`（不再画金色方框），键盘焦点只换字色；暂停页翻页箭头改为 flat 纯文字。 | `menu_settings_text3.png`、`pause_text.png` |
| 换角色在角色周围浅浅发光，或左上角提示 | 换人后 0.55 s 在刚接管的角色外圈画浅金发光；左上角对应头像常驻金圈。不写“现在是谁”。 | `switch_glow.png` |
| HUD 字体看不清、像重影 | 纸卡内 `Label` 去掉 2 px 偏移黑投影（重影来源）；只有直接压在水面的底部文字保留 1 px 投影。 | `hud_text_clear.png` |
| 补充：漂浮木障碍物.zip | 解压只读；01/02/03 按 alpha 紧裁，按组名轮换贴图；水下段用同一张贴图压暗，保留青色下探小箭头；04 断木堆留作后续撞击碎片。 | `screenshots/art_v2/log_art2.png.png` |

## 顺带修复

- 设置/退出确认页：中央角色 rig + 药水在设置页打开时隐藏，不再压住“设置”标题和按钮。
- 主菜单 `--capture-settings` 路径改为走 `_refresh()`，截图与实际打开设置一致。
- `_render_role_row` 在头像后吞掉紧跟的“：/： ”，头像代替名字后不再留孤零零的冒号。

## 性能

`screenshots/ai_art_completion/fps_v3.log`（稳态采样 100×0.05 s，先等 3.5 s 让大纹理完成首帧上传）：

| 场景 | min | avg | med | max |
|---|---:|---:|---:|---:|
| Z1 1600×900 | 165 | 165.0 | 165 | 165 |
| Z2 1600×900 | 164 | 165.1 | 165 | 166 |
| Z3 1600×900 | 165 | 165.0 | 165 | 165 |
| Z1 1920×1080 | 165 | 165.0 | 165 | 165 |
| Z1 1280×720 | 165 | 165.0 | 165 | 165 |

## 回归

窗口化/headless 按测试各自要求跑：

- `menu_v2_probe`（窗口化）15/15 PASS。
- `stage13_tutorial_flow`（窗口化，测试自己要求）9/9 PASS。
- `stage29_tutorial_layout`、`stage56_pause_help`、`stage19_p0_readability` PASS。

**未通过但属于文案预期过期（按制作人要求保留新文案，不改测试）：**

- `stage4_bilingual`：仍断言旧菜单按钮和旧事故横幅文字。
- `stage4_hud_score`：仍断言 snack 文本含 “TURBO”，以及状态卡写“操控/角色名”。
- `stage7_food_readability`：仍断言 snack 文本含 “TURBO/BITT/TUBO/吃”。
- `stage12_tutorial_state`：仍用旧门槛 x=4800（当前教学门槛 5000；stage13 用 5000 PASS）。

**本轮之前就存在的失败，未归因于本轮：**

- `stage3_selftest` 密度/菜单加载 3 条；`stage6_shark_ambush`；`stage22_coupling` 的 `failed_log_destroys_once` / `long_gate_no_left_snap`。
- `stage4_flow`、`stage4_menu_input` 仍按旧菜单按钮命名查找。

## 仍未完成 / 有保留

- 主菜单中央仍是“骑龟”的拆件 rig，不是制作人要求的“兔子举着乌龟”；史莱姆仍偏气球感。任务书写的是先看布局，后续需要专门做一张主菜单插画或重摆 rig。
- Z2 手绘条带只有一条 5763 px 的循环，超长赛程里会重复同一排店面（接缝已处理，重复感仍在）。
- Z1 全景的太阳在开场镜头里经常刚好在屏幕右外侧，只看见水面反光；不是每帧都能看到太阳。
- 水底近景仍是裁出的平面手绘水，没有近景泡沫/焦散；这是“用图水”的代价，后续可由美术补一张近景水。
- `obst_log_04_cut.png`（断木堆）尚未接入任何撞击/破坏状态。
- 未做真人试玩确认；以上“通过”均为截图/数值证据，不等于制作人验收。

## 追加：石头障碍物（制作人 2026-11-21）

`石头障碍物.zip` 里四个 PSD 没有 PNG，用 PSD 合成层按 alpha 紧裁后接入：

- `rock_02_cut.png` → 普通 `SURFACE_ROCK`（`_draw_plain_rock`）：低平岩，视觉底边坐到水线 300，宽度比 110 px 判定框略宽，顶边与判定框同高。
- `rock_01_cut.png` → `HIGH_WALL` 墙身 + 两侧石柱 + 水下基座；`rock_04_cut.png` → 墙楣。用 `_draw_stone_fill` 按 rect 铺满+中心裁切，不拉伸石头纹理；墙楣和墙身之间保留原来的跳跃窗口，判定 rect 未改。
- `rock_05_cut.png`（小块石）已裁好，本轮未接。

证据：`screenshots/art_v2/stone_wall1.png`、`screenshots/art_v2/stone_rock2.png`。
未改 LevelData、碰撞 rect、数值或关卡节奏。
