# TURBBIT 九项修复报告（2026-11-22）

验收单：`LESSONS/REPORTS/qc/tbb-polish-nine.json`。  
本轮只改表现与输入交接；碰撞判定、关卡数据、分数规则未改。

验收状态：1–10 条 pass；第 11 条“有趣性”留给制作人试玩判定（脚本不能代替真人）。  
证据日志：`docs/reports/logs/nine/`（stage79/79b、stage80、intro 连续性）。

## 1. 阴影贴合

- 重写 `race.gd::_draw_contact_shadows`：影子按“身体中心 + 真实接触面”计算，不再用旋转贴图的角点。
- 兔子：骑乘时影子落在壳面；码头段落在甲板；从码头到壳的 45 px 做平滑过渡；落水只画水线环。
- 乌龟：水面只画以壳中心为圆心的涟漪；深潜超过 24 px 不再画悬空椭圆。
- 取证：`stage80_nine_probe` 输出 `SHADOW rabbit_kind=shell dx=0.0 turtle_kind=ripple`。

## 2. 走路扬尘

- `intro_scene.gd` 的尘点改绑脚底/壳底世界坐标；乌龟用 `dust_turtle`（更大、更暖的木色），兔子用 `dust`。
- `intro_overlay.gd` 重画烟团：暖奶油/木色小团 + 深色木屑颗粒，不再用灰白大圆点；水花单独 `splash`。
- 取证：`intro --probe-intro` 日志中 `puffs` 在兔子走段持续 1→5 个，位置随脚底移动。

## 3. 开场不再瞬移/二次起跳

- 根因：`intro_scene` 在兔子还站在码头时把状态设为 `RIDING`；拆件 rig 把 `RIDING` 解释成“坐在壳上”，导致先画在壳上、再瞬移回码头。
- 改为 `IDLE`；只有真正落到壳上后才切 `RIDING`。
- 取证：`intro --probe-intro`，t=4.30→5.75 兔子 `(193,200)→(432,250)`，rig 位置每帧跟随误差 ≤3 px；无回跳。t>5.85 `RIDING` 停在 `(435,278)`。

## 4. 移动动画换成待机动画

- `cutout_rig.gd::_drive_state` 删除跑步剪刀腿循环（原 ±20°、5.5 倍频），换成 `render_idle_rig.py` 的已确认参数：
  - 呼吸/浮沉 `2·sinφ + 0.6·sin(2φ+0.7)`；兔子腿仅 ±1.2°，手臂保持姿势；
  - 乌龟前鳍静止、后鳍 −1.5°·paddle、尾巴 5°，头/颈不动（脸不滑）。
- 保留起跳/蹲伏/落地/受击的姿势强调。
- 取证：`IDLE_LEG_RANGE deg=[0.77,1.20]`、`IDLE_ARM_DEG 0.00`。

## 5. 水面流动 + Z3 水线

- `_wave_offset` 加入真实时间相位；浪线持续横向走。
- 每个水域增加 9 条随时间/镜头移动的高光条、贴水线反光带、漂移泡沫团。
- 关键修复：`_v2_waterline` 此前只有定义、没有调用；现在在 `_draw_world_v2` 里真正绘制（深色压边 + 白泡沫线）。
- Z3：水线下 0–92 px 加冷色暗带，深处压到青绿，和橙色落日天空分开。
- 取证：`WATER_Z1_DIFF 13.37`、`WATER_Z3_DIFF 8.28`（1 s 内水域像素差 >0.35 阈值）；`WATERLINE_Z3 delta=26.24`。

## 6. 切换角色更明显

- 场景内给当前角色加 alpha 外扩描边 shader（4–6 texel，金色），切换瞬间 0.55 s 加亮，之后常亮。
- 脚下常亮金环 + 切换小星。
- HUD 当前角色卡：4 px 金边 + 外发光；非当前卡降亮度到 0.76。
- 取证：`HIGHLIGHT rabbit=1.00 turtle=0.00`，切换后 `HIGHLIGHT2 rabbit=0.00 turtle=1.00`。

## 7. 章鱼触手改成从屏幕下缘伸入

- 主触手底端在 y=940（屏幕外），高 664 px、宽约 520 px，只到墙身下沿 276，不挡 116–270 跳跃窗。
- 上段卷尖从屏幕顶垂到 102；左侧细触手连接上下，避开判定中心；水线泡沫 + 上浮毒气泡。
- 删除原先“把触手贴在 30 px 宽墙框里”的画法。
- 取证：`OCTOPUS_LOWER_PURPLE 0.153`（下半屏 15.3% 品红触手），窗口中心仍空。

## 8. 切乌龟后跳不起来

- 根因 1：`_on_shift_take` 清空 ↑ 缓存后，玩家若一直按住 ↑，新角色再也收不到按下沿。
- 根因 2：兔子落水（RABBIT_WATER）时，乌龟跃起被事故状态挡掉，无法越过触手去救。
- 修复：换人时把“仍按住”的 ↑ 重新算一次按下沿；允许 `RABBIT_WATER` 状态下乌龟跃起。
- 取证：`stage79b` 四种时序全部 `leap_count=1`（按住切、切后按住、切后松开、切后重按）；`stage79` PASS。

## 9. 海鸥/鲨鱼 AI 底稿

- 用本机 ComfyUI（Anima base + cartoony/outlined LoRA）生成：海鸥 5 版、鲨鱼 5 版、章鱼触手 1 版、蟹钳 1 版。
- 两张 sheet：
  - `docs/reports/ai_art_completion/OBSTACLE-SHEET-2026-11-22.png`（全部替换障碍 + 规格）
  - `docs/reports/ai_art_completion/BIRD-SHARK-CANDIDATES-2026-11-22.png`（S1–S5 / K1–K5 候选，S2/K5 已标★）
- 制作人选定：**S2（海鸥滑翔）**、**K5（虎纹老鲨）**。
- 按制作人更正，替换包改为依据 `OBSTACLE-REPLACEMENT-LIST.md`（不是运行时程序画法）：
  - `art_source/sheets/ALL-OBSTACLES-2026-11-22.png`：A–F 六条替换行（触手/河豚/蟹钳/巨蚌/海鸥 S2/虎鲨 K5）
  - `art_source/sheets/ALL-OBSTACLES-RUNTIME-MAP-2026-11-22.png`：游戏内全部 13 个 `kind|identity` → 替换行
  - `art_source/sheets/OBSTACLE-PACKAGE-2026-11-22/` + `.zip`：两张 sheet + A–F 分开单图
- 制作人决定：鲸尾（原 Z2 HIGH_WALL 备选）撤销，全部高墙统一触手；货网统一换海鸥 S2。
- 浮木按制作人要求不列入（8 组）。
- S2/K5 尚未替换进游戏；当前海鸥/鲨鱼仍是程序绘制。

## 未做 / 待人工

- Laigter 法线未接入：平涂手绘风格上用 PBR 法线容易变塑料感，本轮改用手绘接触影/水线。
- “有趣性”需要制作人实际试玩，脚本探针不能代替。
- 新海鸥/鲨鱼底稿等制作人选定编号后再替换进游戏。
