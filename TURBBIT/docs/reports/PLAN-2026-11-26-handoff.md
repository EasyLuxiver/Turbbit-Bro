# TURBBIT 交接规划书（2026-11-26）

## 0. 硬约束（优先于一切）

- **不擅自导出/部署**：没有制作人明确说“导出”，不得 `--export-release`、不得 `tcb hosting deploy`。
- **素材冻结**：不新增 AI 生成/下载素材；需要的新素材由制作人给（本轮已给：开场海滩、背景1、室内场景2、生气符号、欢呼 mp3）。
- **台词不改**：制作人的中文台词一个字都不动，润色必须先问。
- **省流量看图**：不读全分辨率截图/GIF；必须看时用 `python ../tools/thumb.py ... --max 512`，一次一张，看完写文字结论。
- 每次改完至少：`godot --headless --quit-after 3` 无 SCRIPT ERROR。

## 1. 本轮已完成（不要重做）

| 项 | 位置 |
|---|---|
| 荆南圆体完整字体子集（含「奇」） | `assets/fonts/KeinannMaruPOP-Turbbit.ttf`（1056 字形） |
| 开场台词字号 30 / 板 760×112 / 节奏拉长（总 14.4 s）/ 空句不显示 | `scripts/ui/intro_overlay.gd`、`intro_scene.gd` |
| 失控条：教学对话期间也涨 | `scripts/test/tutorial.gd`（test_no_mischief=false） |
| 赛程条圆头胶囊 | `scripts/ui/race_track.gd` |
| 海鸟：固定画幅、扇翅 280 ms、漫画感叹号、俯冲压缩、离场 360 px | `scripts/race.gd` `_draw_bird` |
| 乌龟表情：下潜=憋气、控兔时=发呆、开场不显示、180 ms 弹性过渡 | `scripts/characters/cutout_rig.gd` |
| 兔子跳远：初速 +90、air_max 205 | `scripts/actors/rabbit_controller.gd` |
| 横梁整根上移 10 px（y 130,h 85） | `scripts/systems/level_data.gd` LOW_BEAM |
| Z2 去掉电鳗（恢复鲨鱼）、Z2 有海鸟+鲨鱼 | `level_data.gd` IDENTITY_BY_KIND_ZONE[2] |
| 暴躁河豚黑帮：新 kind `PUFFER_GANG`，Z2 两组 x=16900/31000 | `level_data.gd` + `race.gd` `_draw_puffer_gang` / `_puffer_gang_hit` |
| 河豚群：三角站位、后排先出、前排延迟 0.28 s、弹开瞬间挤压、撞后后顶 600 px、下沉离场 | 同上 |
| 生气符号：制作人手绘 PNG 抠图、加粗、转红、柔边 | `art_source/sheets/生气符号.png` → `assets/art/gang_symbol.png` |
| 河豚按原始比例绘制（不压扁） | `race.gd` `_draw_puffer_gang` |
| 鲨鱼瞄准音删除 | `race.gd` `_pack_begin_warn` |
| 乌龟下潜/上浮共用气泡循环音 | `race.gd` `_dive_loop` |
| 开场/结局沙滩资源 | `assets/art/beach_intro.png`、`beach_end.png`（镜像） |
| 结局：镜像沙滩替换程序沙地、终点门删除 | `race.gd` `_draw_finish_beach` |
| 开场：海滩替换木栈（前层隐藏） | `race.gd` `_draw_intro_dock` |
| Z1 背景换 `背景1` | `assets/art/z1_band.png` + `race.gd` `_v2_panorama` |
| Z3 背景换 `室内场景2`、撤销黄昏配色 | `assets/art/z3_indoor.png` + `level_data.gd` ZONES[2] |
| 欢呼声（连环画开头推音量） | `opening_comic.gd` `_play_cheer`（-46→-18，3.2 s） |
| 浮标上下浮动 | `race.gd` `hazard_offset`（identity=buoy 加 ±9 px 正弦） |
| 氧气气泡统一锚点（疑似重影修复，未实机确认） | `scripts/ui/oxygen_overlay.gd` |

## 2. 未完成（按顺序做）

### 2.1 开场演出（黑屏 → 欢呼 → 拉帘 → 逐行）
- 现状：连环画第一张直接出现；欢呼已在 `opening_comic._ready` 起播。
- 要做：黑场 1.2–1.6 s（只听欢呼）→ 第一张以**拉帘**方式揭开（左右遮罩收开或上下收开，0.5 s）→ 文字逐行显示（现有 typewriter 即可）→ 欢呼在连环画结束前收尾（-18→-40 淡出 0.8 s）。
- 文件：`scripts/ui/opening_comic.gd`。

### 2.2 结尾沙滩
- 现状：`_draw_finish_beach` 画 `beach_end.png`，rect `(x0-320, SURFACE_Y - h*0.44, 1280, h)`。
- 制作人要求：**同一张沙滩、镜像、放在最后**；只保留左边那块沙地。需按实际画面调 rect 宽度/锚点，并确认不再有台词面板残留（已在 `intro_scene._finish` 强制 `overlay.t=999`）。

### 2.3 开场沙滩对齐
- 现状：`_draw_intro_dock` 画 `beach_intro.png` 于 `Rect2(-700, SURFACE_Y - bh*0.44, 1400, bh)`。
- 要做：让沙滩线正好落在角色脚底（`DECK = SURFACE - 62`），并检查镜头平移时不会露边。

### 2.4 氧气气泡重影（仍未确认）
- 已做：`oxygen_overlay.gd` 只保留 `rabbit.position + (0,-54)` 一个锚点。
- 待办：**实机复现**（用 `--capture` 或本地跑）确认是否仍有两套；若仍有，怀疑另一处绘制（`race.gd` 内搜索 `draw_circle(p, 9.5`、`oxygen_bubble_state`），逐个禁用验证。

### 2.5 黑色长方形条 BUG
- 未定位。线索：制作人截图里出现在水线附近；优先查 `_v2_waterline`、`_draw_waterline_band`、`_draw_water_surface_fx` 与 `_v2_wipe_foam` 的 rect 计算；也可能是 HUD 的赛程条在特定分辨率下露底。

### 2.6 Z3 背景没接好
- 现状：`_v2_panorama(cam_x, z3tex, 34000.0, 0.065, z3a, -159.0, 2900.0, 725.0, ...)`，图是 2970×1080（2.75:1），按 2900×725（4:1）会被拉伸。
- 要做：按原比例算高度（2900 → 高约 1054）或收窄 span，并调 `-159.0` 的纵向偏移，让水线对齐 `SURFACE_Y`。

### 2.7 第一条鲨鱼攻击的条纹拖尾 BUG
- 位置：`race.gd` `_draw_pack_shark_lunge` / `_draw_shark_vertical_art` 的速度线；第一条（leader）攻击时会出程序条纹。
- 要做：定位该条纹来源（可能是 `draw_line` 速度线在旋转坐标里未复位），删除或收紧。

### 2.8 Z3 章鱼触手前的黄色程序圆圈
- 现状：`_draw_octopus_wall` 里安全窗小圆点已删，但**毒泡 / 细毒丝**仍在（`_draw_octopus_bubble`、绿色 polyline）。
- 要做：按“彻底删掉程序提示”处理；若删后墙楣不可见，用触手贴图覆盖该段，不要再用程序圆形。

### 2.9 浮木连招手感（仍“勉强”）
- 现状：兔子初速 +90、air_max 205。
- 要做：按 `BRO DIVE` 的实际窗口调（参考 `Tuning.LEAP_HEIGHT`、浮木判定宽 44、`_arm_dive_assist`）；目标：提前跳也能稳稳落到壳上，不擦边。

### 2.10 河豚群与相邻障碍的间距
- 现状：gang1 x=16900（前一组 log2 15837，后一组 rock5 17211）、gang2 x=31000。
- 要做：拉开与最近障碍的距离（前后各 ≥ 900 px），避免画面里和普通河豚/礁石连成一片。

## 3. 交付前检查

1. `godot --headless --path . --quit-after 3`：无 SCRIPT ERROR。
2. `LevelData.groups()` 数量与 kind 分布正常。
3. 本地跑一遍开场→比赛→结尾（可视检查 2.1–2.3、2.6）。
4. 制作人明确说“导出”后，才导出并部署。
