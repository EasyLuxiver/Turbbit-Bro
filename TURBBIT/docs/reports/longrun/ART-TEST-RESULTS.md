# TURBBIT 美术轮测试与回归结果（2026-11-21 · ART-V2）

设备：Windows 11，NVIDIA GeForce RTX 4060 Laptop，Godot 4.7 stable（Vulkan Forward+）。
所有截图都是真实窗口渲染，不是 headless 占位。

## 1. 帧率（`--capture-fps`，真实 RUNNING，60 次采样）

| 分辨率 | min | avg | max | 说明 |
|---|---|---|---|---|
| 1600×900 | 1.0 | **158.3** | 165.0 | 实色叠层水后复测；启动首帧 shader 预热低值 |
| 1920×1080 | 1.0 | **157.2** | 165.0 | 首个采样命中 shader 预热，之后 150+ |
| 1280×720 | 1.0 | **158.6** | 165.0 | 同上 |

结论：目标 60 FPS 达标；首帧低值是启动预热，不是游戏段掉帧。
没有做“改 UI 前 vs 改 UI 后”的同机位 A/B，所以“UI 改动 FPS 降幅 ≤5%”仍为**未验证**。

## 2. 分辨率与区域截图

`docs/.../screenshots/art_v2/final/`：

- `z1_1600x900.png`、`z1_1920x1080.png`、`z1_1280x720.png`
- `z2_1600x900.png`、`z2_1920x1080.png`、`z2_1280x720.png`
- `z3_1600x900.png`、`z3_1920x1080.png`、`z3_1280x720.png`
- 拼图：`final_contact_3x3.png`

UI：

- `ui_menu_zh/en.png`、`ui_pause_zh/en.png`、`ui_result_zh/en.png`、`ui_fail_zh/en.png`
- `ui_menu_1280.png`、`ui_result_1280.png`、`ui_pause_1280.png`
- `ui_finish.png`、`ui_lesson.png`、`ui_contact.png`

## 3. 回归

### 3.1 本轮目标套件（headless，除非注明）

| 场景 | 结果 | 备注 |
|---|---|---|
| `stage70_collision_matrix` | **50 pass / 0 fail** | 碰撞矩阵 |
| `stage72_collision_resolver` | **11 pass / 0 fail** | 碰撞解算 |
| `stage77_stamina_sleep_contract` | **15 pass / 0 fail** | 体力/走神契约 |
| `stage68_stamina_oxygen` | **11 pass / 0 fail** | 体力/氧气 |
| `stage69_stamina_hud` | **1 pass / 0 fail** | 体力 HUD |
| `stage17_oxygen_closure` | 全部 `ok` | 输出里的 `FAILED` 是状态名，不是失败 |
| `stage59_turtle_fail` | **PASS** | 标题含 FAIL 字样，结果为 PASS |
| `stage61_window_rescue` | **3 pass / 0 fail** | 救援 |
| `stage21_shark_pack` | **13 pass / 0 fail** | 鲨群 |
| `stage78_shark_contract` | **10 pass / 0 fail** | 鲨鱼契约 |
| `stage4_menu_input`（窗口 1600×900） | **39 pass / 2 fail** | 2 条是 0.8 内容缩放下字号断言（10.4/12.0 vs 13/15），本轮前已存在 |
| `stage4_menu_input`（headless） | 18 fail | headless 鼠标命中测试无效；窗口运行才是有效结果 |
| `stage75_full_match` | exit 0 | 300 s 内跑完，无断言失败输出（该场景不打印 PASS/FAIL 行） |

### 3.2 既存失败（本轮未改玩法，未修）

这些失败在本轮开始前就存在；`phase-t-hud-score.json`、`feel42-shark-fairness.json` 等报告里已有同样条目：

| 场景 | 失败 | 性质 |
|---|---|---|
| `stage42_shark_fairness` | 7 条 fairness/时序 | 鲨鱼公平性调参，本轮未动 |
| `stage4_hud_score` | 13 条（HUD 当前角色、字号 10.4、rescue 计数、结算固定总分/字号） | HUD/结算旧断言与 2026-11-20 改版不一致 |
| 核心 `stage0/1/3_selftest` | SHIFT 换人、氧气、空中换人、礁石眩晕、密度/间距、菜单返回等 | 玩法/关卡/旧断言；与本轮美术改动无因果关系 |
| `stage4_metrics` | 密度 14.5/12.0/14.4、Z3 空档 7.81 s、单角色 1.00 s、组合 2.17 s | 关卡节奏 |
| `stage2_selftest` | `res://scenes/stage2_selftest.tscn` 不存在 | 脚本引用了缺失场景 |
| `stage4_gear_ab` | 300 s 超时 | 长测 |

**没有**为了让这些通过而改测试判据、隐藏失败或改玩法。

## 4. 未验证 / 未做

- 独立人工复检：真实 race 起跳帧条只做了本轮自检，**没有**第二个审查者。
- 真人试玩：交付时由制作人做；本轮只有脚本/输入路径复证。
- 网格蒙皮（C2）：未做 MeshInstance2D + 权重；仍是 cutout 压缩+Q 弹。
- UI FPS 改前/改后 A/B：未做。

## 5. 制作人追加反馈后的修复验证

| 项 | 结果 | 证据 |
|---|---|---|
| `StyleBoxTexture` 上访问 `bg_color` 报错 | **已修** | `tutorial.gd` 按 StyleBox 类型分别处理；重跑 menu/tutorial 无该报错 |
| 编辑器 `stage21_shark_pack.gd` 找不到 `level_data.gd` | **文件正常** | `scripts/systems/level_data.gd` 存在；headless `stage21_shark_pack` 输出 `ok` 行。编辑器若把项目根开成 `D:\GAMESTUDIO` 就会这样，需开 `D:\GAMESTUDIO\TURBBIT` 或重载项目 |
| 漫画格间过渡 | **已加** | `comic_trans.gif`（14 帧，0.42 s 压黑） |
| 进主菜单淡入 | **已加** | `menu_fade.gif`（10 帧，0.38 s） |
| Z1 海岛背景 | **已接入** | ComfyUI 本地 Anima 生成 `z1_islands_333333.png`；`z1_islands.png`、`final/z1_*` |
| ComfyUI 4x LOGO | **已接入** | `logo_wordmark_4x.png`（1080×760）；`menu_wood2.png` |

## 6. best.json 还原记录

- 本轮回归探针把 `best.json` 写成了 `best_time=3.548` 的假纪录（已知探针副作用）。
- 已按 `docs/reports/STAGE-4.md` 记录的正式玩家纪录还原：
  `{"best_time":296.63,"best_accidents":0,"best_score":-1,"best_streak":54,"score_model":2}`。
- 没有把自动成绩当玩家纪录，也没有用本轮跑分覆盖它。
