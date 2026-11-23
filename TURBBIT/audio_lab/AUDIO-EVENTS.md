# 全部音效事件（代码调用点）

每一条 `AudioManager.play(...)` 都在这里；同一音效可能在多个地方触发。

| SFX ID | 文件 | 行 | 函数/上下文 | 音量 | 附近注释 |
|---|---|---:|---|---:|---|
| `hit_hard` | `scripts/autoload/game_manager.gd` | 227 | `finish_failure` | -4.0 | FEEL-15：氧气耗尽不是普通结算，也不能写最佳纪录；独立失败画面只允许重开/回菜单。 |
| `ui_confirm` | `scripts/autoload/game_manager.gd` | 275 | `toggle_pause` | -6.0 |  |
| `ui_confirm` | `scripts/autoload/game_manager.gd` | 279 | `toggle_pause` | -6.0 |  |
| `ui_confirm` | `scripts/menu.gd` | 453 | `_button_to` | -4.0 |  |
| `ui_confirm` | `scripts/menu.gd` | 526 | `_open_quit_confirm` | -6.0 |  |
| `ui_confirm` | `scripts/menu.gd` | 532 | `_close_quit_confirm` | -6.0 |  |
| `rabbit_jump_01` | `scripts/race.gd` | 1290 | `_arm_rescue_proto` | -4.0 | §6：原型也从真实离壳位置开始。兔子真的起跳、没人接，落点由这一跳决定； |
| `turtle_dive` | `scripts/race.gd` | 1328 | `_process` | -4 | 连按 ↓ 时不要每次翻转都叠一层音效；180 ms 内只播一次。 |
| `turtle_leap` | `scripts/race.gd` | 1533 | `_physics_process` | -4.0 |  |
| `finish` | `scripts/race.gd` | 1995 | `_begin_finish` | -2.0 |  |
| `catch` | `scripts/race.gd` | 2159 | `_apply_carry_result` | -3.0 | 奖励只加不减：不追接的玩家不会因此被多扣，救援失败仍走原来的账。 |
| `rabbit_jump_01` | `scripts/race.gd` | 2223 | `_tick_rabbit` | -4.0 | 必须由玩家切到兔子补这一下，越过墙楣顶再落回壳上。 |
| `rabbit_jump_01` | `scripts/race.gd` | 2234 | `_tick_rabbit` | -4.0 | 因为 tick_air 不看控制权，只受重力。 |
| `rabbit_jump_01` | `scripts/race.gd` | 2245 | `_tick_rabbit` | -4.0 | 宽容跳：壳刚沉下去，但还在 100 ms 内——仍按“从壳上起跳”处理。 |
| `rabbit_jump_01` | `scripts/race.gd` | 2314 | `_tick_rabbit` | -4.0 |  |
| `splash_big_02` | `scripts/race.gd` | 2464 | `_splash_water` | -3.0 | 兔子穿过水线：水花记在真实落点（世界坐标），从这里开始算救援窗口。 |
| `oxygen_low` | `scripts/race.gd` | 3472 | `_update_oxygen` | -5.0 |  |
| `rabbit_jump_01` | `scripts/race.gd` | 3648 | `_guard_precise_bounce` | -4.0 |  |
| `rabbit_jump_01` | `scripts/race.gd` | 3795 | `_spring_overdrive` | -4.0 |  |
| `hit_soft_02` | `scripts/race.gd` | 4506 | `_on_audio_feedback` | -6.0 |  |
| `shark_tell` | `scripts/race.gd` | 4508 | `_on_audio_feedback` | -5.0 |  |
| `ui_confirm` | `scripts/race.gd` | 4510 | `_on_audio_feedback` | -10.0 |  |
| `hit_hard` | `scripts/race.gd` | 4515 | `_trigger_hitstop` | -4 |  |
| `rabbit_land` | `scripts/race.gd` | 4542 | `_spawn_land_splash` | -5.0 | 落地水花记在真实落点；0.4 s 内扩散消失。 |
| `rabbit_jump_01` | `scripts/race.gd` | 4969 | `_apply_sleep_event` | -4.0 |  |
| `shark_bite` | `scripts/race.gd` | 7687 | `_check_shark_attacks` | -3.0 |  |
| `hit_soft_01` | `scripts/test/tutorial.gd` | 155 | `_set_step` | -9.0 |  |
| `turtle_leap` | `scripts/ui/intro_scene.gd` | 121 | `_process` | -4.0 |  |
| `splash_big_02` | `scripts/ui/intro_scene.gd` | 134 | `_process` | -3.0 |  |
| `rabbit_jump_01` | `scripts/ui/intro_scene.gd` | 162 | `_process` | -4.0 |  |
| `rabbit_land` | `scripts/ui/intro_scene.gd` | 172 | `_process` | -5.0 |  |
| `turtle_surface` | `scripts/race.gd` | 1328 | `_process（diving 翻转）` | -10 | 乌龟浮回水面（与 turtle_dive 同一行的三元分支） |
