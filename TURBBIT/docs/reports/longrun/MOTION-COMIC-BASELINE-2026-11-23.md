# 运动/纵深 + 漫画布局基线（2026-11-23）

## 回滚点

`TURBBIT/_attic/2026-11-23/pre-motion-comic/`（8 个脚本/场景 + MANIFEST）

## 已核实的基线

- 输入缓冲：`INPUT_BUFFER_TIME=0.12`（race.gd）
- 土狼时间：`JUMP_COYOTE_TIME=0.10`（race.gd）
- 兔子空中水平上限：`AIR_MAX=150.0`（rabbit_controller.gd）
- 兔子跳跃：`v0=-630`、`g=1050`
- 乌龟垂直：`VERTICAL_SPEED=180`；下潜/上浮/加速度在 Tuning
- 相机：`camera.position.x = turtle.x + 300`，y=300；基线 zoom=1.0（无动态 zoom）
- 前景：没有角色-相机之间的遮挡层；`seaweed_cut.png` 是海藻食物，不是前景
- 漫画：原画 `16:9`，画框高度 74% 视口；对白框 `PanelContainer` 位于 `vp.x*0.30, vp.y*0.70`，宽 `0.56*vp.x`，覆盖原画下沿
- 首次流程：漫画 → 菜单 → 开场动画 → 教学 → 比赛
- Flow（已先改）：绑定 Showtime，`FLOW_TIME=2.4`、速度 `1.07`、海藻叠加 `1.04`、响应 `1.18`
- 失控惩罚（已先改）：`shift_lock_t=max(0.80)`，锁内 SHIFT 排队，解锁补发

## 本轮判定边界

- 自动测试与真人试玩分开记录。
- 未做的 A/B（出水回收、空中三档、Zoom、前景）标 DEFERRED，不伪造 PASS。
- 漫画/首启验收以三档分辨率截图 + 流程测试为准。
