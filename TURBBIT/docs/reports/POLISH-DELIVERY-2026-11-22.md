# TURBBIT 交付：自然/流畅修正（2026-11-22）

按制作人口径：**教学不算正式一局**；漫画不动；音频冻结；5 组过紧连招放宽；
水面做成“自然、不穿帮”的版本。本轮只改表现、计时口径和关卡间距，不改碰撞判定/分数规则。

## 1. 教学不计入正式一局

`scripts/test/tutorial.gd::_resume_race_now` 现在在交接时重置：

- `race_time = 0`
- `accident_count / total_score / score_log / clean_pass_count`
- 连招/喂食/救援/联合事故计数、`best_streak`
- 氧气、乌龟体力、`waterlogged`、事故状态、`bro_meter`

已经跑过的赛道进度（`passed_groups`）保留，位置也保留；交接后计时/计分从 0 开始。

取证：`stage81_polish_contract` 通过；`stage50_tutorial_fade`、`stage34_first60` 通过。

## 2. 水面重做

之前的做法是“固定浪形 + 竖切片”：切片之间有接缝、水线像程序画的，而且浪冠/水体是两张互不相干的图。
现在改为：

- **连续网格**：`_make_wave_mesh` 生成一整块贴图网格，顶边逐点跟随浪形，底边在屏幕外；没有竖切片缝/截断。
- **三层方向浪**：`_wave_offset` = 长涌（620 px，20 px 振幅）+ 中浪（300 px，8 px）+ 碎浪（120 px，2.6 px），各自速度不同；加缓慢包络。
- **UV 轻微扰动**：水体/第二层水体的 UV 随真实时间做 ±0.012/0.018 的横向+纵向扰动，手绘水体内部也会流动，不是整块平移。
- **手绘泡沫带**：新增 `foam_strip.png` / `foam_strip2.png` 两张不同种子的无缝泡沫纹理；沿浪头铺两层，逐顶点 alpha 由“浪高 + 坡度 + 噪声”决定，只在浪峰/陡坡出白沫，不再是一条均匀白线或程序圆点。
- **局部冲量**：落水、落壳、乌龟下潜/跃起给水面一个 2.2 s 衰减波；浪形会对角色动作有反应。
- **去除**：128 条竖切片、程序白线、14 个漂移泡沫圆点、80 px 蓝色浪冠条带（它会在水线下方留硬边）。

取证：

- `stage80_nine_probe`：`WATER_Z1_DIFF 11.06`、`WATER_Z3_DIFF 22.70`（1 s 内水域像素差 >0.35 阈值），`WATERLINE_Z3 delta=26.24`。
- 1600×900 稳态 `FPS min/avg/med = 165/165/165`，无绘制 error。
- 自己看过 512 缩略图：Z3 落日水面有明确水线/反光；Z1 水面有连续浪形和手绘泡沫，不再有竖切片缝。

剩余限制：Z1 的水体本身是手绘渐变（`z1_water.png`），整体仍偏平；如果还要更强的“水体纹理/反光”，下一步应换一张更有波纹的 Z1 水体或上 shader+弹簧方案（参考仓库已记录在 `FULL-REVIEW-2026-11-22.md`）。

## 3. 放宽 5 组过紧连招

| 组 | 原间隔 | 现间隔 |
|---|---:|---:|
| rock3 → birdC | 1.00 s | **1.55 s** |
| birdC → wall1 | 1.77 s | 1.77 s（保持） |
| wall3 → beam7 | 1.75 s | **2.21 s** |
| shark9 → bird8 | 1.97 s | **2.44 s** |
| bird9 → rock12 | 1.65 s | **2.12 s** |

做法：`rock3 -120 px`、`beam7 +120 px`、`bird8 +120 px`、`rock12 +120 px`；只改 x，不增删组、不改 kind/判定。

## 4. 顺手修的自然/流畅问题

- 失败页提示“R / ENTER 再来一次”，现在 R 在 `FAILED` 状态也真的重开（`game_manager.gd`）。
- 暂停帮助第 4 页从“会发飘”改成真实的“走神 → 满条漏电把你电回去”（`locale.gd`）。

## 验收

- `stage81_polish_contract`：PASS（教学重置 + 失败页 R + 5 组间距）
- `stage50_tutorial_fade`：PASS
- `stage34_first60`：PASS
- `stage79b_hold_up_shift`：PASS
- `stage71_collision_shadow`：PASS
- `stage4_hud_layout`：PASS
- `stage80_nine_probe`：PASS
- 1600×900 FPS：165 稳定

音频按制作人要求冻结，未动。漫画未改。障碍替换包暂停，未动。
