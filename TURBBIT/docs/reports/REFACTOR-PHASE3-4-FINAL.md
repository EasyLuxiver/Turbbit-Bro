# Phase 3 / Phase 4 最终报告

分支：`refactor/input-state-phase1`　基线：`8988faf`
本轮没有新建提交：工作区改动全部未提交（制作人未要求提交）。
未导出、未打包、未部署、未改 `best.json`。

---

## PART A｜Phase 3：资源与显示职责

### A1. 体力

| 项 | 结果 |
|---|---|
| `stamina` 数值 / 恢复 / 消耗 / 力竭 / 松开闸门 / 第一格恢复 / 再下潜条件 | 全部只在 `turtle_controller.gd` 写 |
| race 写入 | 0（grep 证据：非测试脚本里 `turtle.stamina* =` 无命中） |
| HUD | 只读 `race.turtle.stamina*`，无赋值 |
| 参数 | `STAMINA_MAX 180 / DRAIN 24 / RECOVER 80 / EXHAUST_LOCK 1.5 / SLOW 0.3` 未改 |

### A2. 氧气

数值仍只有一份：`GameManager.oxygen`。race 不再直接赋值，改走五个规则接口：

| 接口 | 用途 |
|---|---|
| `set_oxygen(v)` | 重置/事故后设定 |
| `raise_oxygen(v)` | 至少抬到 v（救援完成） |
| `add_oxygen(v)` | 上限内加（SHOWTIME 奖励） |
| `drain_oxygen(dt)` | **唯一消耗入口** |
| `recover_oxygen(dt)` | **唯一恢复入口** |

grep：`GameManager.oxygen =` 在正式脚本中 0 处。

### A3. 氧气显示与消耗

| 场景 | 气泡显示 | 氧气数值 |
|---|---|---|
| 正常骑壳下潜 | 显示（兔子真的在水下） | 不消耗，满值也不变 |
| 正常回水面 | 隐藏 | 按原规则恢复 |
| 真正落水 | 显示 | 消耗 |
| 救援水下阶段 | 显示 | 消耗 |
| 救援抬升中 | 按实际水下状态 | 不消耗（接住后不再扣） |

两个规则仍是独立函数：`_should_show_oxygen_bubbles()` 与 `_should_drain_oxygen()`；
HUD 只读 `race.oxygen_bubbles_visible()`。

### A4. Phase 3 专项（stage73，10 项全 PASS）

```
ride_dive_bubbles_no_drain   diving=true bubbles=true ox 7.00->7.00
ride_surface_display_correct bubbles=false ox=7.00
fall_drains_oxygen           ox 7.00->5.68 bubbles=true
rescue_drains_oxygen         ox 5.68->5.27
surface_recovers_oxygen      ox=5.00
exhausted_blocks_dive        diving=false
release_recovers_stamina     stamina=180.0 gate_open=true
first_segment_redive         diving=true stamina=174.0
pause_keeps_resources        stamina=88.0 ox=4.20
hud_read_only                stamina=180.0 ox=7.00
```

回归：stage68 / 15 / 17 / 69 全 PASS。

---

## PART B｜Phase 4：清理与最终验收

### B1. 状态写入审计

| 状态 | 唯一所有者 | 其他模块 |
|---|---|---|
| 输入快照 | `InputResolver` | 只读（`_input_held/pressed/released/axis`） |
| `speed` / `vertical` / `diving` / `standby_dive_t` | `TurtleController` | race 只发 `halt/force_speed/speed_floor/speed_ceiling/cancel_dive/clear_standby_dive` |
| `stamina*` | `TurtleController` | 只读 |
| `oxygen` 数值 | `GameManager` | race 调规则接口；HUD 只读 |
| 碰撞结果 | `CollisionResolver` | 只读；位置修正在 race 两处落地 |
| HUD | 无状态写入权 | 只读 |

本轮修掉最后一处越权：`turtle.standby_dive_t = 0.0`（换手清理）改成
`turtle.clear_standby_dive()`。

### B2. 旧 MISCHIEF / drift 删除清单

| 删除项 | 删除前引用 | 说明 |
|---|---|---|
| `_tick_drift_autonomy()` | 1（自身定义） | 旧“自动趴低”已停用 |
| `_bitt_autocrouch_t/_left/_fb_t` | 声明 + 重置 | 只被上面那个函数使用 |
| `scripts/ui/bicep_gauge.gd` + `.uid` | 0 | 旧三格力气条，HUD 已改画小拳头 |
| locale `hud.oxygen*`（4 条） | 0 | 旧氧气条 |
| locale `hud.undertow / hud.stamina_empty / hud.drift_distracted / drift_restless / drift_mischief / drift_recovering` | 0 | 旧 drift/暗流 HUD |
| locale `feedback.leap_underwater / shark_intervention / bird_attack / drift_autocrouch` | 0 | 旧反馈 |
| locale `prompt.catch` | 0 | 旧提示 |

保留：走神度系统（`_sleep`、`_tick_sleep`、`_draw_sleep_fx`、四阶段姿态）、
`drift_impair` 输入延迟、所有仍被正式代码或测试引用的共用函数。

### B3. 鲨鱼提醒改图标（制作人当面要求）

“瘦鲨压过来了 / 胖鲨盯上兔子了 / 鲨鱼群围上来了”三句文本删除，改成 HUD 直接画
红色鲨鱼图标（身体 + 背鳍 + 尾鳍 + 浅色腹部 + 速度线），位置在底部中央。
老大三句（要求 SHIFT / 准备跃起 / 现在跃起）保留文字，因为它们是操作指令。
对应 locale 键 `feedback.shark_pack/fat/thin` 一并删除。

### B4. 第二次障碍扩展验证（stage74）

只用运行时数据表接入两个新障碍，碰撞核心无改动：

| 障碍 | 响应 | 验证 |
|---|---|---|
| `TEST_BAR` | block_bar | 腹部 SLIDE、法线 (0,1)；左沿 BLOCK、法线 (-1,0) |
| `TEST_OVERHEAD` | head_only + head_needs_leap | 壳不挡；跃起时 HIT |

`collision_resolver.gd` 内无 `TEST_`、无 `SURFACE_ROCK`；`LevelData.KIND_SPEC` 无测试项；
运行时配置在测试结束时清空。

### B5. 测试分类

见 `docs/reports/TEST-STATUS.md`：21 个测试 PASS；4 个历史测试标
`STALE_ASSERTION`（stage42/35/3p/6）；stage29 标 `BLOCKED_BY_EXISTING_ISSUE`；
stage11/62 断言更新后 PASS；stage29/58/66 的不确定性已修基础设施。
没有任何测试被删除、移出清单或标成 PASS。

### B6. 完整回归（17 项）

stage68 / 70 / 72 / 57 / 45 / 58 / 63 / 53 / 65 / 66 / 67 / 3_selftest /
13_catch_matrix / 15 / 17 / 21 / 32：**全部 PASS**。
stage58 连跑 4 次稳定（143–165 FPS）。

### B7. 真实窗口整局（stage75）

脚本自动驾驶、不关判定、不关终点：

```
FULL MATCH: PASS finished=true x=59273 state=RESULT
used=[slide, dive, leap, block, hit, rescue, finish]
```

覆盖：正常输入、跃起、下潜、上浮、体力、头部 HIT、龟壳 BLOCK、腹部 SLIDE、
Q 弹、鲨鱼三拍、落水与救援、结算。截图：`screenshots/full_match_*.png`。

### B8. 模块结构

```
InputResolver ──快照──> Race 事件层 ──意图──> TurtleController（speed/vertical/diving/stamina）
                          │
                          ├─ CollisionResolver（HIT/BLOCK/SLIDE + 修正建议）
                          │        └─ Race 两处位置落地（turtle / rabbit）
                          ├─ GameManager（oxygen 数值 + drain/recover 规则）
                          └─ HUD（只读：stamina / oxygen / diving / 状态）
```

### B9. R009 记录

- `tbb-refactor-phase1-input`：原始 R009 **FAIL 保留**（标准晚于产物）。技术验证通过，
  交付流程偏差未关闭。
- `tbb-refactor-phase2-collision`：8/8 pass，R009 pass（标准先于代码）。
- `tbb-refactor-phase3-resources`：6/6 pass。
- `tbb-refactor-phase4-cleanup`：7/7 pass。

### B10. 本轮修改文件

```
scripts/systems/collision_resolver.gd       新增
scripts/test/stage71_collision_shadow.gd    新增
scripts/test/stage72_collision_resolver.gd  新增
scripts/test/stage73_resource_separation.gd 新增
scripts/test/stage74_obstacle_extension.gd  新增
scripts/test/stage75_full_match.gd          新增
scenes/stage71..75 *.tscn                   新增
scripts/race.gd                             输入/碰撞/氧气接口/阴影对照
scripts/systems/input_resolver.gd           模拟轴
scripts/actors/turtle_controller.gd         速度命令/取消下潜/清 standby
scripts/actors/rabbit_controller.gd         空中转向参数
scripts/autoload/game_manager.gd            氧气规则接口
scripts/autoload/locale.gd                  删旧键、鲨鱼文案改图标
scripts/ui/hud.gd                           快照读取 + 鲨鱼图标
scripts/ui/bicep_gauge.gd(.uid)             删除
scripts/test/stage11/29/42/35/3p/6/58/62/66 断言/基础设施/状态标签
docs/reports/*                              报告
```
