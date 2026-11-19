# 输入 / 移动 / 碰撞重构 — Phase 2 报告（碰撞裁决层）

分支：`refactor/input-state-phase1`
范围：统一碰撞裁决层。未改走神、鲨群、评分、障碍布局、氧气参数、Q 弹距离/时间/计分。
未导出、未打包、未改动 `best.json`。

## 1. 结构

新增 `scripts/systems/collision_resolver.gd`：只做几何判定，返回接触数组，**不写**任何角色
的 speed / vertical / diving / stamina / position（grep 证据见 §7）。

一条接触记录包含：

```
type(CLEAR/HIT/BLOCK/SLIDE) · key · kind · identity · part(head/shell/belly)
rect · normal · point · correction(Vector2) · index · co_parts · solid_lock
```

`co_parts` 保留同一障碍上同时接触的部位（头 + 壳），所以同一帧多个接触不会被压成一个结果。

## 2. 所有权表

| 结果 | 判定者 | 落地者 |
|---|---|---|
| HIT | `collision_resolver.detect_turtle`（含 `head_needs_leap` / `head_exempt_leap`） | `race._check_hazards` 查索引后照旧进 `_turtle_contact`（Q 弹/扣分/事故/教学） |
| BLOCK | 同上（`correction` + `solid_lock=true`） | `race._resolve_turtle_solid` / `_resolve_rabbit_solid`，各自只有一个落地点 |
| SLIDE | 同上（腹部沿下表面 / 浮木上下沿，`solid_lock` 视几何） | 同上；`solid_lock=false` 的腹部滑出不归零速度 |
| 兔子实心 | `collision_resolver.detect_rabbit_solid` | `race._resolve_rabbit_solid` |

运动状态仍归 Phase 1 的规则：`speed/diving/stamina` 只有 `TurtleController` 写；
`shell_blocked` 只有 `_resolve_turtle_solid` 写；碰撞位置修正只有
race.gd:3232（龟）和 race.gd:3195（兔）两处。

## 3. 碰撞类型规则

- **HIT**：头部判定框（内缩 2 px）压到障碍。礁石/横梁要求跃起，高墙跃起时放行，
  鲨鱼/闸门/浮木不要求。事件层仍用 roles/弹回锁保证“同一接触只结算一次”。
- **BLOCK**：壳体接触实心体。墙/闸/礁石只做水平推出（左进左出、右进右出，不越过障碍）；
  浮木按最近的上/下/左沿推出，永不向右推。
- **SLIDE**：腹部在下沿时沿下表面滑出（力竭顶礁石/闸门），以及浮木上/下沿的滑动。
  不默认向下弹；只有几何上确实在障碍中心下方才走 SLIDE。

## 4. 新旧对照（影子阶段）

`stage71_collision_shadow`：32 s 脚本巡航 + 每组障碍前“不作为 / 正确动作”两遍定点重放，
新旧判定逐帧比较，输出 `docs/reports/longrun/collision-shadow.json`。

```
COLLISION SHADOW: PASS  diffs=0 frames=2400 x=56649
```

首轮影子抓到 6 条不一致，全部是同一原因：鲨群专场期间被隐藏的普通障碍，旧判定跳过、
新裁决层仍看到。已在障碍收集处补上同样的过滤，之后为 0。迁移完成后 `_shadow_head`
保留为常开可选的保护（`collision_shadow=true`），用来防以后再出现“事件层与几何层看法不同”。

## 5. 迁移步骤与文件

| 步骤 | 内容 | 文件 |
|---|---|---|
| 1 | 新增裁决层 + 障碍数据表 + 影子对照 | `scripts/systems/collision_resolver.gd`（新） |
| 2 | 龟壳 BLOCK/SLIDE 接管 | `scripts/race.gd` `_resolve_turtle_solid` |
| 3 | 头部 HIT 接管 | `scripts/race.gd` `_check_hazards` + `_turtle_head_hit_index` / `_contact_hit` |
| 4 | 去掉重复实体推出 | 旧的逐组 rect 循环已删除；兔子实心也改为读裁决层 |
| 测试 | 影子 / 专项 / 数据驱动新障碍 | `scripts/test/stage71_collision_shadow.gd`、`stage72_collision_resolver.gd` 及对应 `.tscn` |

事件层仍按 kind 决定“说什么、扣什么”（`_turtle_contact` 的提示语、事故类型、教学）。
这是事件策略，不是碰撞几何；新增障碍不再需要在几何层加 if。

## 6. 专项测试

`stage72_collision_resolver`：

| 用例 | 结果 |
|---|---|
| 同一障碍头 + 壳同帧 | contacts=2，co_parts=["head","shell"] |
| 同帧两个障碍（头墙 + 壳墙） | hit=head_wall、block=shell_wall，contacts=3 |
| 壳先接触、头随后接触 | 先 block=1/hit=0，前进后 block=2/hit=1 |
| Q 弹锁期间 | 第一次 streak=1，锁内第二次仍为 1 |
| 顶住后离开 | first=true，after=false |
| 数据驱动新障碍 `TEST_SLAB` | hit=1/block=1，推出后不再相交 |
| Q 弹距离 | 普通 150、重击 200（与迁移前一致） |

回归（全部 PASS）：

| 测试 | 结果 |
|---|---|
| stage70_collision_matrix | PASS（壳只碰不弹、头碰弹回、深处起跳先浮再跃） |
| stage71_collision_shadow | PASS，diffs=0 |
| stage57_physics_feedback | PASS（动态浮标单次推离） |
| stage45_bounce_recovery | PASS（弹回档位、第六次失败） |
| stage58_real_window | PASS，真实窗口 165 FPS |
| stage63 / stage53 / stage3_selftest / stage68 | PASS |
| stage61_window_rescue / stage4_playful_rescue_continuity | PASS（救援闭环） |

## 7. 证据

- 裁决层无写操作：`grep -nE "\.(speed|diving|stamina|vertical)\s*=|\.position\s*=" collision_resolver.gd` → 无命中。
- 位置修正只两处：race.gd:3232（turtle）、race.gd:3195（rabbit）。
- 龟壳位置与迁移前逐像素一致：stage70 `shell_only_no_bonk x=1099.0`（迁移首版曾因内缩尺寸算成
  1102，已改回用完整体尺寸）。

## 8. 历史失败 vs 新增失败

历史失败清单（本次未删、未改判据），全部保持原状：

| 测试 | 失败项 | Phase 2 后 |
|---|---|---|
| stage42_shark_fairness | early_leader_0_hits / wrong_leader_hits / wrong_thin_hits / late_thin_hits | 同 4 条 |
| stage35_combo_audit | dual_rabbit_passes_rock3 / rock8 / rock10 / rock3_tide_phases | 同 4 条 |
| stage3_playtest | 计分与 rock2 接触相关 | 同 |
| stage6_balance_matrix | 引用已删除的 MISCIEF/drift | 同 |
| stage11_shift_relay | 3_dive_to_jump_clever | 同（基线 8988faf 逐字段一致） |
| stage29_dive_handoff | 18 行中 4 行 | 同（该测试本身不确定，已实测） |
| stage62_shark_alignment | tracking_limited（moved=300，要求跟随受限） | 早于本次重构：鲨鱼改“锁定当前目标”后 tx 直接跟随；`_tick_shark_pack` 不经过碰撞层，其余 3 条仍 PASS |

新增失败：**0**。所有保留回归项 PASS。

## 9. 已知边界

- `_check_hazards` 里仍有按 kind 的事件分支（提示语、事故类型、教学），这是事件层，
  不是几何层；几何层已无 kind 分支。
- 动态浮标的“真实接触反馈”（`_turtle_dynamic_bump`）仍用原始头部框，不是 HIT，
  它不触发事故/弹回，保持不变。
- 鲨鱼实体攻击（三拍）仍走自己的判定，不在本轮范围内。
