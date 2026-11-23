# 视觉表现回退与保留（2026-11-22 晚）

制作人反馈上一版：角色被压暗、障碍方框和安全箭头奇怪、下潜深度线奇怪、移动障碍的椭圆影子一直跟着。以下已按反馈回退。

## 已撤掉
- **角色轻法线默认关闭**：正式流程 `light_strength=0`，不再用法线压暗。Laigter 法线仍留在 `art_source/character_normals/`，只在启动参数 `--light-pilot` 时启用；角色亮度改由下面的整体提亮控制。
- **障碍判定方框 / 安全侧虚线走廊 / 箭头**：代码已删除。
- **乌龟 740 下潜深度线 / 深度尺 / 740 标签**：代码已删除。
- **障碍通用椭圆阴影**：`_draw_hazard_ground()` 不再画暗色椭圆；巨蚌、浮标的专属椭圆阴影也删除。`_draw_soft_shadow()` 现在只用于兔子/乌龟的接触阴影。
- 旧试点截图已搬去 `_attic/2026-11-22/`，没有删除。

## 保留 / 减少后
- **角色身后长尾迹已删除**：不再画拖到远处的 V 形浪臂、壳尾/船首长白沫和水珠；只留壳后几圈很短的水纹。
- **Z2 吊网取消，换回海鸥**：`IDENTITY_BY_KIND_ZONE` 不再把 Z2 的 `LOW_BIRD` 换成 `cargo_net`；`rock7` 的显式 `cargo_net` 也去掉。Z2 的海鸟重新走 `_draw_bird()` 俯冲海鸥，碰撞也回到海鸥的 `bird_pose()` 时机。
- **角色整体提亮**：`cutout_rig.modulate = (1.10, 1.08, 1.04)`，固定机位 A/B 平均亮度 **+7.45%**（R +9.24%、G +7.15%、B +3.95%）。
- **水面浪边**：原来的 1.6 px 连续白线改成有厚度、有起伏的手绘泡沫带，带不等距小浪冠；不再是直线。
- **浮标回到原版程序化**：生成式贴图停用，恢复红白桶身 + 桅杆/灯 + 锚绳；删除固定三颗蓝点和程序化鼓起的浪。未使用的 `obstacle_buoy_cut.png` 已搬去 `_attic/2026-11-22/`。

## 证据
- 提亮/水面/浮标四联图：`docs/reports/readability/BRIGHT-WATER-2026-11-22.png`
- 提亮 A/B 原图：`docs/reports/readability/bright-off.png` / `bright-on.png`
- 水面近看：`docs/reports/readability/waterline-zoom4.png`
- 浮标原版：`docs/reports/readability/buoy.png`
- 最终四联图：`docs/reports/readability/READABILITY-FINAL-2026-11-22.png`
- 干净四联图：`docs/reports/readability/READABILITY-CLEAN-2026-11-22.png`
- 近/远障碍（无框、无椭圆影）：`docs/reports/readability/near-gate.png`、`far-gate.png`
- 下潜状态（无深度线）：`docs/reports/readability/dive-clean.png`
- 尾迹已缩短：`docs/reports/readability/surf-wake.png`
- Z2 海鸥（无吊网）：`docs/reports/readability/seagull-z2.png`
- 复跑入口：`scenes/stage84_readability.tscn`

## 测试备注
- `stage80_nine_probe`、`stage82_dive_spam`、`stage84_readability` 均通过。
- `stage8_obstacle_identity` / `stage9_runtime_identity` 仍有与本轮无关的旧数据不一致：54/55 组、Z2 的 `rock4/rock5` 显式 `sea_rock`、以及若干 `hint.motion_*` locale key 缺失；本轮没有顺手改关卡数量/旧身份表。

## 还没做
- 障碍仍是 immediate-mode 绘制，没有逐张法线；这轮已明确不在正式流程启用角色法线，也不再给障碍加通用阴影。
- `mooring_pontoon`、`canal_eel`、`LOW_BEAM` 梁体仍没有专用手绘贴图。
- 兔子/乌龟的游泳、平衡、起跳、落地循环仍需要画师动画。
