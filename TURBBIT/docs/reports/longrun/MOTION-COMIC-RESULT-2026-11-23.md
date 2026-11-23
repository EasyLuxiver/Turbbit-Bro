# 运动纵深 + 漫画布局/首次流程 — 结果（2026-11-23）

## A. 实际改动

- `scripts/race.gd`
  - 新增时间戳龟壳尾迹：`_trail_pts/_trail_clock/_tick_trail/_draw_trail`。
  - 水面短线、水下气泡、出水水滴；绘制在 `race._draw()` 内、障碍/角色之前。
  - Flow 绑定 Showtime，速度改为 +5%，海藻叠加 +3%，响应 +18%，2.4 s。
  - 输入缓冲 `0.15`、土狼时间 `0.13`（B 组）。
  - Z1 天空顶端局部压暗 2.5%，不动水面/角色。
- `scripts/autoload/game_manager.gd`
  - `shift_queued` 排队补发；`flow_shift_free`；`story.json`/`story_flow_done` 持久化。
- `scripts/actors/turtle_controller.gd`
  - `flow_speed_scale`、`flow_response`；目标深度/碰撞不变。
- `scripts/ui/opening_comic.gd`
  - 原画 68% + 下方独立对白区；纯色纸面 + 1 px 墨线（不再贴纸纹图片）、头像、纯台词。
  - 原画上不再有气泡/旁白/页码/翻页按钮；7 s/格；K/任意键保留。
  - 黑场 0.42 s + 魔法爆裂停留 0.78 s；首次结束接开场动画。
- `scripts/ui/intro_scene.gd`、`scripts/test/tutorial.gd`
  - 保存剧情进度；只有 tutorial_done 才写 `story_flow_done=true`。
- 新增测试：`stage96_flow_penalty`、`stage97_trail_probe`、`stage98_boot_flow`；更新 `stage11_story_flow` 为新首次流程。

## B. 实验结果

| 项 | 结果 |
|---|---|
| 输入缓冲 / 土狼 | A 基线 0.12/0.10；B 采用 0.15/0.13。A/B 真人对照 **DEFERRED** |
| 出水回收 | 未改，**DEFERRED** |
| 空中控制 150/165/175 | 未改，**DEFERRED** |
| Zoom 1.0/1.04 | 未改，**DEFERRED** |
| 前景视差 | 未改，**DEFERRED**（避免遮挡角色/障碍） |
| Z1 明度 | 只压天空顶端 2.5%；修改前后同机位对照 **DEFERRED** |
| Flow | +5% 速度、1.03 海藻叠加、1.18 响应、2.4 s；stage96 PASS |
| 尾迹 | 0.04 s 采样、0.45 s 寿命、12 点、180 速度门限；stage97 PASS |

## C. 视觉证据

- 漫画布局（干净版）：`docs/reports/comic-layout-2026-11-23/opening-{1,2,3}-{1280x720,1600x900,1920x1080}.png`
- 尾迹视频（1280/1600/1920，60 FPS 固定录制，339 帧/5.39 s）：
  `docs/reports/trail-video/trail-{1280x720,1600x900,1920x1080}.avi`
- 首次流程录屏（1280×720，43 s，漫画→黑场→分镜→教学）：
  `docs/reports/first-flow-video/first-flow-1280x720.avi`
- 尾迹静态：`docs/reports/readability/trail-surface.png`、`trail-dive.png`、`trail-exit.png`
- Z1 对照：`docs/reports/z1-contrast/z1-before.png`、`z1-after.png`
- 兼容/回归截图：`docs/reports/readability/puffer.png` 等

### 测试环境

- Windows 11，Godot 4.7 Forward+，RTX 4060 Laptop
- 视频用 `--write-movie --fixed-fps 60` 录制；实际是固定 60 FPS，**未验证低帧率环境**
- 三档截图：1280×720、1600×900、1920×1080

## D. 验收状态

- Task 2 漫画布局/首次流程：**PASS（自动测试 + 三档截图）**
- 尾迹：**PASS（自动采样 + 三档连续 AVI）**；低帧率验证 **DEFERRED**
- 首次流程录屏：**PASS（1280×720 AVI）**
- Z1 前后对照：**PARTIAL**，截图已出；是否“明显改善”由制作人判断
- Flow/软锁：**PASS**
- 输入缓冲/土狼 B：**PARTIAL**，真人 A/B 未做
- Z1 明度：**PARTIAL**，前后对照截图未做
- 出水回收、前景、空中三档、Zoom：**DEFERRED**
- 最终组合回归：**PARTIAL**，自动测试通过，真人未做
- 首次流程中途退出：**UNVERIFIED**（代码只在 tutorial_done 写完成标记）
- 长台词：**PARTIAL**，现有两句台词未溢出；未专门构造超长文本

## E. 最终参数

- 尾迹：`TRAIL_SAMPLE=0.04`, `TRAIL_LIFE=0.45`, `TRAIL_MAX=12`, `TRAIL_MIN_SPEED=180`；水面约浪线+22 px，水下气泡。
- 输入：`INPUT_BUFFER_TIME=0.15`, `JUMP_COYOTE_TIME=0.13`。
- Flow：`2.4 s`, 速度 `1.05`（海藻叠加 `1.03`），响应 `1.18`；Showtime 触发。
- 失控：`0.8 s` 软锁 + 排队补发。
- 漫画：原画 68%、对白区下方；`PANEL_TIME=7.0`。

## F. Producer 待验收

1. 尾迹在水面/下潜/出水是否自然，尤其 1280×720 和低帧率。
2. 输入缓冲/土狼 B 是否比 A 更跟手，是否带来意外跳。
3. 漫画对白区头像、纸面、长台词和多分辨率是否可读。
4. 首次启动不插菜单、后续启动进菜单是否符合预期。
5. 以上未做的 A/B（出水回收、前景、空中、Zoom）是否还要继续。

## 追加：Producer 反馈项（同日）

### 文本 / 教学

- 码头四句改为：兔子“啊，我咋变成龟壳了？！” → 乌龟“啊，我咋感觉视角到处乱窜呢？” → 龟壳“应该是那家伙干的！” → 龟壳“追上他！”，随后跳水。
- 四句放在开场动画码头段（镜头停稳后、跳水前）；教程结尾不再重复。
- 教程标题保留“龟壳”；step1 改为“喂，注意前面呀。”；step1_on_turtle 改为“SHIFT可以换我来！”；step2/step3 改为龟壳说明；step4 变成兔子/龟壳两行问答；`tutorial.fail` 改为“噢小心！看前面”。
- 删除重复 hint：`tutorial.step2_hint_on_rabbit`、`tutorial.step3_hint_on_turtle`、`tutorial.step4_hint`；`tutorial.outro` 不再显示。
- 教学面板加入兔子 + 龟壳两个头像（同时在场，台词随步骤切换）。
- 英文同步，码头/失败提示加入 OOPS 语气。
- 正赛砍掉 8 条重复/气氛提示（`feedback.clean`、`feedback.shark_miss`、`feedback.leap`、`banner.hit`、`banner.stun`、`banner.pickup`、`world.showtime_pop`、`feedback.turbo_switch`）。

### 视觉

- 河豚不再吃 `submerged` 灰绿 tint，恢复原画颜色。
- 开场兔子/乌龟按各自接触点对齐到同一条 DECK 水平线。
- 开场不再绘制角色背后的控制光晕。
- 第一句时增加兔子小头像 + 箭头指向龟壳。
- 漫画对白区宽度严格等于原画宽度，两侧留黑；第一格加入 1.06→1.0 的开幕推镜，格间过渡改为 0.55 s 平滑压黑。

### ComfyUI 木栈候选

- 侧平视版本 6 张：`docs/reports/dock-candidates-side/dock_side_01..06.png`
- 联络表：`docs/reports/dock-candidates-side/dock-side-candidates-2026-11-23.png`
- Desktop 文件夹：`C:\Users\26549\Desktop\dock-side-candidates-2026-11-23\`
- 尚未接入游戏，等 Producer 选版本。

### 追加证据

- 首次流程最终录屏：`docs/reports/first-flow-video/first-flow-1280x720.avi`（约 43 s）
- 开场码头：`docs/reports/intro-dock-2026-11-23/intro_00..07.png`
- 漫画干净版三档：`docs/reports/comic-layout-2026-11-23/`
- 河豚颜色：`docs/reports/readability/puffer.png`
- 尾迹三档视频：`docs/reports/trail-video/`
- Z1 对照：`docs/reports/z1-contrast/`

### 追加状态

- 码头四句 / 教学双人台词：**PASS（stage11 5/5）**
- 教学同屏双头像：**PASS（代码/流程；未被截图验收工具正确捕获）**
- 河豚颜色：**PASS（截图）**
- 开场脚底线 / 去光晕 / 兔子箭头：**PASS（截图）**
- 漫画宽度/黑边/第一格推镜：**PASS（三档截图）**
- 木栈候选：**已生成 6 版，待 Producer 选择**
- 正赛提示删减：**PARTIAL**，已删 8 条重复/气氛提示，真人体验未做
- 低帧率、真人 A/B、中途退出：仍 **DEFERRED / UNVERIFIED**

## 追加 2：木栈接入 + 未完成项（同日）

### 木栈（制作人指定第 1 张）

- 源图：`docs/reports/dock-candidates-side/dock_side_01.png`，按 0.52 缩放烘焙成两条世界坐标长条：
  - `assets/art/intro_dock_back.png`：甲板 + 右端圆头 + 水下桩。
  - `assets/art/intro_dock_front.png`：四根木桩（含绳结），由 `scripts/ui/intro_dock_front.gd`
    画在 `cutout_rig` 之后 —— 兔子/乌龟走过时会被木桩挡住一截。
- 世界矩形：`Rect2(-2400, 202.64, 2800, 117.36)`；甲板面约 70 px 厚、木桩露出甲板约 27 px。
- 制作人 2026-11-23 追加：整体下沉 8 px（脚底线 DECK 230→238），甲板下沿浸进水面约 6 px，木桩继续到水下 313。
- 甲板在 x>390 的部分整体清空，跳水点就是圆头端，不再露出一截方角。
- 烘焙脚本：`tools/build_intro_dock.py`（改比例/间距/端头只改这里的常量）。
- 证据：`docs/reports/intro-dock-2026-11-23/intro_00..07-{1280x720,1600x900,1920x1080}.png`。

### 水草前景

- 制作人 2026-11-23：先不加。代码保留，`race.gd` 的 `NEAR_PARALLAX_ENABLED=false` 一行开关。

### 未完成项（原 DEFERRED）

| 项 | 做法 | 证据 |
|---|---|---|
| 空中控制三档 | `AIR_MAX` 150/165/175 实测：滞空水平位移 423.7 / 438.1 / 447.4 px；默认 165，`--air=N` 可切 | stage101 PASS |
| 出水回收 | 破水后 0.15 s 内收掉残留上浮速度；同时保留 SURFACING 姿态 | stage101：exit_t=0.13、vy -166→无残留 |
| 前景视差 | 水草/珊瑚 1.15x 世界环绕，只压屏幕下沿，低 alpha、按区域水色压暗；画在角色之前，不遮挡。**当前按制作人要求默认关闭**（`NEAR_PARALLAX_ENABLED=false`） | `screenshots/.../parallax_check2.png`；FPS 95 vs 无层 96 |
| Zoom 1.04 | 速度 220→260 + 合拍推到 1.04，6/s 插值；不改跟随目标 | stage96：flow 1.025 → 结束 1.007 |

### 追加 2 证据

- `screenshots/ai_art_completion/intro_03.png`、`intro_04.png`（木栈 + 前景视差）
- `screenshots/ai_art_completion/parallax_check.png`、`parallax_check2.png`
- `docs/reports/dock-candidates-side/_cap_check_thumb.png`（端头圆角检查）
- 自动测试：stage11 5/5、stage96 PASS（含 zoom/air）、stage101 PASS、stage97/98/91/94/90 PASS、stage56 PASS、stage82 PASS

### 仍然未验证

- 真人手感（空中 165 是否跟手、出水回收是否“收得住”）。
- 低帧率尾迹、中途退出、超长文本。
- 木栈在 1600×900 / 1920×1080 的实际观感（目前只看过 1280×720 与烘焙预览）。

## 追加 3：漫画文字 / 启动报错

- 漫画对白行改为贴顶（`SIZE_SHRINK_BEGIN` + 弹簧），第一格单行旁白出现在第一行，页脚仍在框底。
- 第二次启动进菜单的 `remove_child` 报错：`opening_comic._ready()` 里的
  `go_to_menu()` / `start_game_flow()` 改为 `call_deferred()`，父节点加子节点期间不再切场景。
  复现验证：先写 story_flow_done，再跑 `--quit-after 240 opening_comic.tscn`，无任何 ERROR。

## 追加 4：暂停点快照（2026-11-23 晚）

### 本轮已改

- **龟壳头像**：`bro_portrait.gd` 新增 `shell` 角色（`crops_v2/tutorial_shell.png`，按比例放进方框）；
  HUD 与 banner 的 ROLE_WORDS 把「龟壳 / 小龟壳 / SHELL」映射到 shell，乌龟才用乌龟脸；
  banner 的 `_segments` 在头像后自动吃掉冒号；`bro_say` 在 who=turtle 时用龟壳头像。
- **文本**：`sleep.full_rabbit` 改为「兔子：现在的视角变成我了！」 / `TUBO: NOW THE VIEW IS MINE!`；
  `D:\Luxiver_OS\game_copy.csv` 同键已同步。
- **河豚 = 判定框**：身体底边贴判定框底边（水线），最大姿势身体高 = 框高，随浪 ±3 px；
  运行时帧改为 264 px + 6 px 深棕描边（`tools/build_puffer_frames.py` →
  `assets/art/puffer_anim_0*_runtime.png`，开 mipmaps），解决缩小后描边消失导致的“发灰”。
  `stage94` 的期望路径同步更新。
- 漫画第一格台词贴顶；启动 `remove_child` 报错用 `call_deferred` 修掉；
  木栈整体下沉 8 px、x>390 截断并保留圆头。

### 已验证

- `stage11` 5/5、`stage91`、`stage94`、`stage96`、`stage101` PASS。
- 河豚：`docs/reports/readability/puffer.png`（放大对照 `_puffer_zoom3.png`）。
- 漫画：`docs/reports/longrun/feel11/opening-1.png`、`opening-2.png`。
- 木栈：`docs/reports/intro-dock-2026-11-23/`。

### 追加验证（继续后补完）

- 龟壳头像已验证：
  - 大字反馈 `docs/reports/readability/banner-shell.png`：龟壳图标 + 「快失控啦！」（无冒号）；
  - 底部提示 `docs/reports/readability/hint-shell.png`：龟壳图标 + 「气不多了——切回我这边，我带你上去。」。
- 其他障碍对照结果：浮标 / 吊装货箱 / 漂流货箱 / 浮台 / 低梁 / 海鸥 的绘制本来就按判定框定位
  （浮标截图 `docs/reports/readability/buoy.png`），本轮唯一的越界者是河豚，已改成按判定框放。
- 河豚放大对照：`docs/reports/readability/puffer-zoom.png`。
- 临时探针 `tools/probe_banner.*` 可重复取证（is_runner 模式）。
- 仍未做：河豚从角色身边经过的录像、低帧率、真人手感。
- `docs/reports/locale_dump.json` 与 `tools/dump_locale.*` 是文本对比工具，保留。

## 回滚点

`TURBBIT/_attic/2026-11-23/pre-motion-comic/`
