# 输入 / 移动 / 碰撞重构 — Phase 1 报告

分支：`refactor/input-state-phase1`（基于 `8988faf`）
范围：只做“输入与状态归属”。碰撞裁决迁移（Phase 2）、氧气/体力解耦（Phase 3）未开始。
未导出、未打包、未改 Web/EXE、未动 `best.json`。

## 1. 做完的事

### 1.1 输入只读一次

新增 `scripts/systems/input_resolver.gd`：每个物理帧把 `up/down/left/right/shift/pop`
读成一份 `held / pressed / released` 快照。

`race._physics_process` 的第一行：

```gdscript
_input_resolver.tick()
_input_frame = Engine.get_physics_frames()
```

其余代码统一走四个入口，不再各自去问 `Input`：

| 入口 | 用途 |
|---|---|
| `_input_held(a)` | 持续按住（下潜、漂移干扰、缓冲沿检测） |
| `_input_pressed(a)` / `_input_released(a)` | 按下/松开沿（Phase 2 备用） |
| `_input_axis(neg, pos)` | 竖直/水平方向（吃海藻判定、兔子空中转向） |
| `race.input_held(a)` | 给 HUD 的只读入口 |

不在物理帧里（暂停、结算、测试直接调函数）时自动退回直读 `Input`，所以旧测试的
`Input.action_press` 注入方式原样有效。

改动到的读取点：暂停/开场早退、`_buffer_input`、兔子下潜意图、`_tick_bro_catch`、
`_gated_down`、`_tick_drift_impair`、HUD 体力提示、兔子空中转向。

### 1.2 状态归属

乌龟的速度和姿态现在只有 `turtle_controller.gd` 写。`race.gd` 表达事件时改发命令：

| 状态 | 唯一写入者 | race 用的入口 |
|---|---|---|
| `speed` | `TurtleController._tick_surfboard` / 命令方法 | `halt()` `force_speed(v)` `speed_floor(v)` `speed_ceiling(v)` |
| `diving` / `standby_dive_t` | `TurtleController` | `cancel_dive()` |
| `stamina` / `stamina_*` | `TurtleController` | 只读 |
| `leap_pending` | `TurtleController.request_leap()` | 只读 |
| `shell_blocked` | race 碰撞裁决写入 | 控制器在 tick 里折算成速度 0 |
| 兔子空中水平 | `RabbitController.tick_air(..., steer)` | race 传入快照方向 |

`grep` 证据：`race.gd` 里已无 `turtle.speed = / diving = / stamina =`；非测试脚本里除
fallback 外无直接 `Input.is_action_*`。

## 2. 行为不变量（Phase 1 不改手感）

- 水下按 ↑ 仍然先浮回水面再跃起：`request_leap()` 的 pending 逻辑未动。
- 跃起仍是“按下沿”，按住不放不会连跳：`_buffer_input` 的手写沿检测保留原样，
  只把输入来源换成快照。
- 体力松开闸门、shell_blocked 归零速度、Q 弹回距离、鲨鱼三连、神游节奏全部未动。
- 所有改动是等价替换：`halt()` = `speed = 0.0`，`force_speed()` = `speed = v`，
  `speed_floor/ceiling` = `maxf/minf`，`cancel_dive()` = `diving = false; standby_dive_t = 0.0`。

## 3. 验证

| 测试 | 结果 | 关键证据 |
|---|---|---|
| stage68 stamina/oxygen | PASS | gate7 下潜过闸 stamina=106.8、松开恢复、shell_blocked 恢复、氧气只在救援/落水变化 |
| stage70 collision matrix | PASS | shell_only_no_bonk streak=0、head_hit_bounces streak=1、pending_leap_from_depth leap_count=1 |
| stage57 physics feedback | PASS | 动态浮标单次推离、不后退 |
| stage45 bounce recovery | PASS | 弹回档位 2、第六次失败 |
| stage58 real window | PASS | 真实窗口 165 FPS，跳跃/空中换手/接力接回/暂停全部过 |
| stage63 shark three beat | PASS | 引路→胖→瘦，目标角色正确 |
| stage21 / stage32 / stage53 | PASS | 鲨鱼包、时序、神游抓握概率 |
| stage15 / stage17 / stage3_selftest | PASS | 氧气失败、救援闭环、自我测试 |
| stage12 / stage4_surfboard / stage5_e3_ollie / stage13_catch_matrix | PASS | 技能、冲浪板、ollie 跃起、接住矩阵 |
| stage69 stamina HUD（改后重跑） | PASS | 小拳头/提示随快照显示 |

## 4. 已知遗留失败（本次未动）

| 测试 | 现状 | 判断 |
|---|---|---|
| stage42_shark_fairness | 4 条（wrong_thin/late_thin 等） | 旧断言写的是改动前的鲨鱼锁定/判定框 |
| stage35_combo_audit | rock3/8/10、rock3 潮汐相位 | 旧的岩石路线假设 |
| stage3_playtest | `passed=53 scored=52`、`rock2` 接触 | 旧计分/碰撞断言 |
| stage6_balance_matrix | 全表 FAIL，引用已删除的 MISCIEF/drift 字段 | 旧机制已移除 |
| stage11_shift_relay | `3_dive_to_jump_clever` 一条 | 接力判定早于本次重构；输入路径与原实现等价 |
| stage29_dive_handoff | 18 行中 4 行不达标 | 下潜接手阈值，早于本次重构 |

这些测试没有删、没有改判据、没有标 pass。它们的失败原因与本次改动无因果关系：
本阶段所有改动都是等价替换（输入值与原来同一时刻读到的值相同，赋值表达式展开相同），
且 stage11/29 的注入方式（`Input.action_press` 后手动步进）在新路径下读到的状态不变。

## 5. 未做 / 风险

- 未做：碰撞裁决迁移（Phase 2）、氧气与体力规则解耦（Phase 3）、输入重绑（Phase 4）。
- 回滚：Phase 1 的改动集中在 5 个文件（新增 `input_resolver.gd`，改 `race.gd`、
  `turtle_controller.gd`、`rabbit_controller.gd`、`hud.gd`），可整段退回。

## 6. R009 流程偏差（保留 FAIL）

QC 记录 `tbb-refactor-phase1-input` 的原始判定不变：

```
[FAIL] delivery_qc_record (R009)
FAIL: 验收标准写于 2026-11-19T20:32:32，晚于产物修改时间
```

- 偏差事实：Phase 1 的代码先落地、验收标准后登记，标准晚于产物。
- 制作人裁定：不重写同一份代码去凑时间戳，保留技术成果，如实记录偏差。
- 本轮定位：**技术验证基本通过，交付流程存在未关闭偏差**。
- 后续约束：Phase 2 的所有验收标准先登记，再做任何产物修改。

## 7. Part A 补充

### 7.1 stage11 / stage29 基线对照

基线 = 干净的 `8988faf` worktree（`d:/_tbb_base/TURBBIT`，拷贝同一份 `.godot`
导入缓存，同一 Godot 4.7、同一命令、同一注入方式）。

| 测试 | 8988faf 基线 | Phase 1 分支 | 结论 |
|---|---|---|---|
| stage11_shift_relay | FAIL，`3_dive_to_jump_clever`，relay 字典逐字段相同（continued=false, elapsed=1.417, score=0） | FAIL，同一条、同值 | 已有问题，非 Phase 1 引入 |
| stage29_dive_handoff | rows=18 bad=4 | rows=18 bad=4 | 已有问题 |

stage29 追加对照：把 Phase 1 的快照临时关掉（helper 全部退回直读 `Input`）连跑两次，
两次结果互不相同 —— 该测试本身不确定（依赖 `await process_frame` 的时序），
不能拿单次行值当回归判据。基线行与当前行的 `turtle_hit`/`carry_frames` 差异属于今天
早先的头部判定/救援改动，不是 Phase 1 的输入归属。

### 7.2 InputResolver 保留模拟轴

`tick()` 除了 held/pressed/released，还按 `AXIS_PAIRS` 读一次 `Input.get_axis` 存成浮点；
`race._input_axis()` 在物理帧内用快照浮点值，帧外退回设备。键盘仍是 ±1/0，手柄摇杆的
模拟量不再被压扁。

改后重跑：stage68 / stage70 / stage5_e3_ollie PASS；stage11 失败行与基线逐字段一致（确定性测试）。
