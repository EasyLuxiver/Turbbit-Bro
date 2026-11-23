# TURBBIT 美术执行：待决策 / 质量止损队列

规则：真岔路、质量止损、需要制作人决策，不停止执行；先记录在这里，继续做其他任务。
只有所有任务都做完、或制作人明确说“停”，才停下来汇报。

| 日期 | 项 | 类型 | 现状 / 影响 | 当前默认处理 | 下一步 |
|---|---|---|---|---|---|
| 2026-11-21 | 水面 A 色标 ±3 | 质量 | 反射/光柱/高光叠加后局部采样比 A 色标深约 10–15 | 不标 QC pass；继续做深度和背景 | 最终水面试色时再判 |
| 2026-11-21 | 波浪拼贴接缝 | 质量 | 已做右边缘 crossfade 无缝瓦片，待截图确认 | 保持形状，只做技术接缝处理 | 看截图；不合格回退 |
| 2026-11-21 | 石头造型 | 决策 | 制作人本轮先不做 | 保持现状，不裁不改 | 等制作人另行授权 |
| 2026-11-21 | 蒙皮撕裂风险 | 质量 | 躯干蒙皮若撕裂，不能冒充通过 | 两次失败降级 cutout 压缩并记录 | 继续其他动作 |
| 2026-11-21 | ComfyUI 生成件不合格 | 质量 | 风格/边缘不达标时不能硬用 | 拒用/保留裁切并记录 | 继续下一件 |
| 2026-11-21 | UI 裁切分辨率不足 | 质量 | 大面板裁切放大可能糊 | StyleBox + 角件；必要时 ComfyUI 补 | 继续其他界面 |
| 2026-11-21 | Godot 运行/截图 | 阻断 | 正常 race 与最小项目启动后无输出、无截图；编辑器挂起；Godot MCP server 已停止 | 先做不需要 Godot 的 UI 资产裁切/ComfyUI；定时重试运行 | 恢复后补水面截图与 QC |

## 2026-11-21 03:20 进度与待办

- 水面：A 档提亮 + 近/中/远层次（反射/光柱/粒子/焦散）；波浪改为**每条一张拉满屏的图**，消除平铺接缝。制作人早前说过“别改形状”，这是为消除“一块一块”的技术处理，需制作人复核。截图 `screenshots/art-preview.png`。
- UI：HUD 奶油卡片/棕描边/12px 条；菜单奶油面板 + 透明 LOGO；结算奶油面板 + 棕字；共享 `UiTheme` 同步。截图 `screenshots/stage0_menu.png`、`screenshots/stage4_result.png`。
- Godot MCP：editor 启动后 bridge 仍 offline；CLI 截图可用；MCP 待重试。
- ComfyUI：模型/节点齐全，但本地 server 启动在 aimdo 初始化后退出/无监听；待重试，不重复下载。
- 下一步：暂停页验证、HUD 头像/参考条、背景分层视差、兔子起跳趋势/落壳下蹲（自检+复检）、海藻等小障碍 ComfyUI。

## 2026-11-21 03:30 UI 核心验收截图

- HUD：奶油卡片、棕描边、12px 状态条；`screenshots/art-preview.png`。
- 菜单：奶油面板 + 透明 LOGO + 奶油按钮；`screenshots/stage0_menu.png`。
- 结算：奶油面板 + 棕字 + 奶油按钮；`screenshots/stage4_result.png`。
- 暂停：奶油面板 + 棕字 + 奶油按钮；`screenshots/stage4_pause.png`。
- 待办：背景分层视差、水面深度加强、兔子起跳/落壳动画（自检+复检）、HUD 头像/参考条、海藻等小障碍。

## 2026-11-21 04:55 真实 race 跳跃失败

- 真实 race 的 `--capture-jump` 帧：`screenshots/anim_real/_strip.png`。兔子**没有离壳**，14 帧都在壳上；脚本调用了 `rabbit.launch`，但画面没有反映。
- 可能原因（未定）：race 的 tick 在 launch 后把状态写回 RIDING / mount 立即接回 / cutout rig 的 state 读取与 position 同步冲突。
- 结论：C 的 art-preview demo 通过复检，但**真实 race 起跳未通过**；已记 deferred，下一步查 race tick 与 mount。不算交付。

## 2026-11-21 05:05 真实 race 跳跃第二次失败

- 改成真实输入路径：`GameManager.set_control("rabbit")` + `Input.action_press("up")` 两帧 + release；帧条 `screenshots/anim_real/_strip2.png` 仍显示兔子留在壳上。
- 未定位：可能是窗口未聚焦时 Input action 不进入 race 的缓冲、`turtle.is_at_surface()`/控制条件不满足，或 race tick 把状态写回。
- art-preview 的 demo 已通过独立复检；真实 race 的 C 仍未通过，不冒充。

## 2026-11-21 05:15 真实 race 跳跃调试读数

- `--capture-jump` 打印：
  - pre: ctrl=rabbit, mount=RIDING, surface=true, rabbit=RIDING
  - post: ctrl=rabbit, mount=RIDING, rabbit=RIDING
  - `_tick_rabbit` 里的 JUMPDBG 没有打印 → `rabbit_controlled` 在该帧为 false，或 jump 分支未到达。
- 下一查：`_rabbit_refuse_t`、`rabbit_stun`、`_sleep_phase`、`_tick_rabbit` 调用条件；不靠猜。

## 2026-11-21 05:45 Z2 截图标志未生效

- `--zone2-shot` 把 turtle 放到 13050，但截图 HUD 仍是“区域 1/3、赛程 0/54”，画面还是 Z1 海滩，不是 dock。
- 说明 zone/GameManager/camera 没随传送更新；Z2 真实 race 仍未验证。art-preview 的 Z2 dock 仍在。

## 2026-11-21 18:10 Z2 截图修好，顶带仍在

- 把 `--zone2-shot` 移到 turtle.reset 之后，并设置 current_zone=2 / note_zone(2)；HUD 已显示区域 2/3，dock 出来了，截图 `screenshots/stage4_race.png`。
- 顶部仍有一条棕色带：加了 Z2 sky 矩形也没盖掉，说明还有后画的棕色层（或 dock crop 的上边）盖在天空上；未定位。
- Z2 水面仍偏深；Z3 未截图。A 仍未达标。

## 2026-11-21 18:25 Z2 修好；Z3 仍错

- Z2 顶部棕色带根因是旧的 Zone2Dock 层；`--zone2-shot` 里 `_hide_art_dock` 后消失。Z2 水体加亮色 tint，截图 `screenshots/stage4_race.png`（区域 2/3）。
- Z3：`--zone3-shot` 仍显示区域 2/3、dock，不是 Z3 礁石；zone/camera 还是没切到 3。未定位，已记 deferred。

## 2026-11-21 19:10 ART-V2 本轮新增待办 / 保留项

| 项 | 类型 | 现状 | 当前处理 | 下一步 |
|---|---|---|---|---|
| Z3 条带上沿横线 | 已解决 | 礁岩改 flood-fill 天空/海面抠除，只留礁岩叠在落日渐变上 | `z3_rock_cutout.png`；截图 `screenshots/art_v2/z3_cutout.png`、`final/z3_*` | 抠图内有少量白色高光/小孔，可手工补 |
| 浪冠重复感 | 质量（minor） | 已用制作人 `波浪.png`/`波浪2.png` 两形状交替 + 10 块高度循环；仍能看出一定节奏 | 保留制作人形状，不抹平 | 若制作人可再给 1–2 个浪形，重复感会进一步下降 |
| C2 网格蒙皮 | 质量止损 | 仍是 cutout 压缩 + Q 弹，不是 MeshInstance2D 权重蒙皮 | 按止损写明“蒙皮未做/未通过”，不冒充 | 需要制作人确认是否投入网格蒙皮 |
| 独立人工复检 | 流程 | 真实 race 起跳帧条只做本轮自检 | 已如实写“未做独立复检” | 交付时由制作人或第二人复检 |
| UI 改动 FPS A/B | 验证 | 只有改后 153–158 avg，没有改前同机位对照 | 不写 pass | 需要时用旧版截图/帧率补对照 |
| 失败页参考插画 | 素材 | `UI参考图.png` 里的水下插画仅约 215×140，直接铺会糊 | 暂用 cutout 兔/龟 + 正式龟壳；未上采样 | 若允许用 ComfyUI 4x 放大，再接入 |
| 终点场景插画 | 素材 | 参考图里约 440×140，铺 1080p 会糊 | 结果页仍用程序化终点背景 | 同上，需放大后接入 |
| art-preview 分支 | 一致性 | `--art-preview` 仍走旧预览背景，未与正式 race 的 `_draw_world_v2` 合并 | 只保证正式 race；预览仅作参考 | 下一轮可合并成同一套 |
| 既存玩法测试失败 | 回归 | `stage42`/`stage4_hud_score`/核心 stage0/1/3 等有既存失败 | 不修、不隐藏；见 `ART-TEST-RESULTS.md` | 需另开玩法/测试对齐任务 |
| ComfyUI | 工具 | 本轮本地 Anima 生成 Z1 海岛、4x 放大 LOGO/边框贴图；未上传素材 | 未重复下载模型 | 需要更大 Z1 横向条带时再生成 |
| Z1 海岛是屏幕锁定天空盒 | 方案 | 岛不会随镜头横向滚动，只做 ±42 px 极慢漂移；避免同一座岛每 1600 px 重复 | 先按“远处景观”处理 | 若制作人要求岛随镜头滚动，需生成更宽的 4k 横向条带 |
| Z1 海岛大小/距离 | 质量 | 当前岛占画面中央，偏“近岸岛屿”；制作人若要更远，可改用 111111 或重新生成更小的岛 | 保留 333333 | 等制作人看图决定 |
| 漫画第一格 | 已改 | 开场三格漫画都用同一张海岛图做背景，角色/道具放前景沙滩 | `opening-1/2/3.png`、`comic_trans.gif` | 已按“第一个场景”扩展到三格 |
| 漫画第三格魔毯 | 决策 | 第三格魔法师仍坐在红色魔毯上；任务书写“不恢复飞毯等已废弃叙事元素” | 保留既有内容，未擅自改叙事 | 是否换成热气球/船/直接去掉，需制作人确认 |


## 2026-11-21 20:42 AI ART COMPLETION

- 新的延期/拒用/待决策清单见 `docs/reports/ai_art_completion/ART-DEFERRED.md`。
- 重点：Z2 店面重复、手绘水层、HUD 小纸卡、鸟/鲨/浮木/高墙最终剪影、漫画角色、完整音效事件、字体授权、独立复检。
