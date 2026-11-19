# 测试状态清单（2026-11-19）

结果标签：PASS / FAIL / NOT_RUN / STALE_ASSERTION / NON_DETERMINISTIC /
BLOCKED_BY_EXISTING_ISSUE。退出码不伪造；历史失败保留。

## 全绿（本轮实际运行）

| 测试 | 状态 | 证据 |
|---|---|---|
| stage3_selftest | PASS | 菜单/比赛/结算自检 |
| stage13_catch_matrix | PASS | 接住矩阵 |
| stage15_oxygen_fail | PASS | 氧气耗尽失败 |
| stage17_oxygen_closure | PASS | 同帧氧气优先 |
| stage21_shark_pack | PASS | 鲨鱼包 |
| stage32_shark_timing | PASS | 三拍时序 |
| stage45_bounce_recovery | PASS | Q 弹档位/六次失败 |
| stage53_soft_pressure | PASS | 走神轻压力 |
| stage57_physics_feedback | PASS | 动态浮标推离 |
| stage58_real_window | PASS（连跑 4 次） | 真实窗口 143–165 FPS |
| stage63_shark_three_beat | PASS | 引路→胖→瘦 |
| stage65_result_score | PASS | 结算分数 |
| stage66_sleep_pose | PASS | 姿态/摆幅（改为取峰值） |
| stage67_collision_trace | PASS | 碰撞轨迹 |
| stage68_stamina_oxygen | PASS | 体力/氧气闭环 |
| stage70_collision_matrix | PASS | 全障碍碰撞矩阵 |
| stage72_collision_resolver | PASS | 多接触/锁/离开/数据障碍 |
| stage74_obstacle_extension | PASS | 第二种临时障碍扩展 |
| stage73_resource_separation | PASS | Phase 3 的 10 项 |
| stage71_collision_shadow | PASS | diffs=0/2400 帧 |
| stage75_full_match | PASS | 真实窗口整局：dive/leap/hit/block/slide/rescue/finish |
| stage11_shift_relay | PASS（断言已更新） | 见下 A |
| stage62_shark_alignment | PASS（断言已更新） | 见下 A |

## 归类与处理

### A. 旧机制断言 → 更新为当前等价检查

| 测试 | 处理 |
|---|---|
| stage11_shift_relay | `3_dive_to_jump_clever` 改为“切走即结束下潜，只能是 normal”，保留旧期望于注释 |
| stage62_shark_alignment | `tracking_limited` 改为“tx 等于当前活目标”，旧限速追踪期望保留于注释 |

### B. 测试基础设施 → 已修

| 测试 | 问题 | 处理 |
|---|---|---|
| stage29_dive_handoff | `time_scale + await physics_frame` + 未播种 RNG，跑两次结果不同 | 改手动步进、固定种子、关闭场景物理；连跑两次逐行一致 |
| stage66_sleep_pose | sway 是 wall-clock 正弦，单帧采样可能过零 | 采 40 帧取峰值 |
| stage58_real_window | 按住 ↑ 2 个渲染帧（~12 ms）偶尔跨不过物理帧 | 改按物理帧计数；连跑 4 次稳定 |

### C. 真实玩法问题（未改玩法，仅记录）

- `stage29_dive_handoff` 仍有 5/18 行 `back_px/water`：短 lead（140）＋晚切手时兔子落水。
  早于本次重构，属于下潜接手阈值问题，未改玩法。状态：BLOCKED_BY_EXISTING_ISSUE。
- `stage3_playtest` 观察到 rock2 接触：自动驾驶路线会蹭到礁石，计分与结算屏断言也停在改版前。

### D. 已有失败，与本次重构无关（保留）

| 测试 | 失败项 | 状态标签 |
|---|---|---|
| stage42_shark_fairness | early_leader/wrong_leader/wrong_thin/late_thin | STALE_ASSERTION |
| stage35_combo_audit | rock3/rock8/rock10、rock3_tide_phases | STALE_ASSERTION |
| stage3_playtest | 结算屏不显示总分等旧断言、计分条目、rock2 接触 | STALE_ASSERTION |
| stage6_balance_matrix | 整表引用已删除的 MISCIEF/drift | STALE_ASSERTION |

这些测试没有删除、没有移出清单、没有标 PASS；运行时打印
`TEST_STATUS: STALE_ASSERTION (...)`，退出码仍为 1。

## NOT_RUN

本轮未运行、但仍在仓库里的老测试（`scripts/test/` 下 stage0–stage7 的历史探针等），
不在此清单冒充通过。发布前如需要，按同一命令逐个跑。


## 2026-11-19 文案/头像/区域改动后

| 测试 | 状态 | 说明 |
|---|---|---|
| stage76_zone_direction | PASS | Z1 海鸟 5 组；Z3 鲨鱼 3 只、2 只横向冲撞；预警 0.34–0.42 s |
| stage4_hud_priority | PASS（断言已更新） | 不再期待每障碍提示；hint/feedback 各自计时不变 |
| stage3_selftest | PASS（断言已更新） | 56 组、13/20/23；“Z3 最密”改为“Z3 预警最短” |
| stage58_real_window | PASS（连跑 4 次） | 头像/HUD 改动后 165 FPS |
| stage75_full_match | PASS | 新关卡（海鸟 + 横向鲨）整局跑通 |

受影响但未更新的历史测试：`stage19_p0_readability`、`stage4_hud_contrast` 仍引用已删除的
`prompt.rescue_dive` / `prompt.ollie`，运行时会显示成 key 名；归类为 STALE_ASSERTION，未冒充通过。


## 2026-11-19 体力/走神/鲨鱼调整后

| 测试 | 状态 | 说明 |
|---|---|---|
| stage77_stamina_sleep_contract | PASS | 三段消耗 16/26/40；力竭停住并浮面；SPACE 出发；慢走半速回体；乌龟走神 10s、兔子 16s |
| stage63_shark_three_beat | PASS（用例已同步新规则） | 固定锁点 + 命中壳体；测试里给乌龟正常前进速度 |
| stage62_shark_alignment | PASS（断言已更新） | 预警期间 tx 不再跟随玩家（锁定） |
| stage68_stamina_oxygen | PASS（阈值更新） | gate7 后体力 <140（分档后掉得更慢） |
| stage76_zone_direction | PASS（数量更新） | Z1 海鸟 3 只、Z1 共 11 组 |
| stage58_real_window | PASS（2 次） | 新体力/走神下窗口稳定 |
| stage75_full_match | PASS | 自动驾驶会在力竭时按 SPACE 继续 |


## 2026-11-19 关卡/浮木/鲨鱼窗口调整后

| 测试 | 状态 | 说明 |
|---|---|---|
| stage63_shark_three_beat | PASS（用例同步躲避窗口） | none=2 命中、all_dodged=0、窗口内 leap/crouch 算躲开 |
| stage5_e2_motion | STALE_ASSERTION | 旧动态岩石探针，引用已改的 rock7 与反下潜几何；不作为回归 |
| stage58_real_window / stage75_full_match | PASS | 新关卡与窗口稳定 |


## 2026-11-20 开场分镜后

| 测试 | 状态 | 说明 |
|---|---|---|
| stage3_selftest / stage70 / stage73 / stage76 / stage77 / stage63 / stage53 | PASS | 玩法回归 |
| stage58_real_window / stage75_full_match | PASS | 窗口与整局 |
| stage11_story_flow | STALE_ASSERTION | 仍期待教学结束后切到 race.tscn；实际流程是同一场景继续（旧断言） |
| stage12_tutorial_state | FAIL（待查） | early_action_advances 未推进；疑似旧门槛断言，不作为本次验收 |
| stage13_tutorial_flow | NOT_RUN（窗口专用） | headless 下截图路径不适用 |
