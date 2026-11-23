# TURBBIT 美术完整收尾报告（2026-11-21 · ART-V2）

任务类型：CONTROLLED WRITE。本轮**没有**导出/构建/打包/部署/提交 Git；`best.json` 未改；
原始素材只读；没有把素材上传到外部服务。

## 0. 一句话结论

背景/水面、真实 race 起跳、UI 纸面/头像/徽章已经按制作人 `art_source/sheets` 的风格重做，
QC 主项有证据、PASS；但 **C2 网格蒙皮未做（按止损用 cutout）**、**完整回归仍有既存失败**、
**没有独立人工复检/真人试玩**。因此本轮**不宣称“美术收尾全部完成”**，停在制作人验收点。

## 1. 本轮完成

### 1.1 背景与水面（A2/D4/A3/A1/D1/D2）

- 新增 `race.gd::_draw_world_v2`：三区共用“天空渐变 → 云 → 远岸 →
  中景条带 → 水体 → 浪冠 → 倒影”一套结构，不再铺平色块。
- **Z1 改成开阔海上场景**：用 ComfyUI Anima 生成 1536×864 的“远处海岛 + 棕榈 + 开阔海面”，
  屏幕锁定 + 极慢漂移，地平线对齐水线 300；不再用海滩城镇条带。
- Z2 完整 `背景.png`（含天空/云，不再用裁掉天空的 dock_crop）、Z3 礁岩条带；
  三区按 palette 平滑过渡，去掉区域边界竖线。
- Z3 原平橙天空改为落日→地平线淡蓝渐变 + 云 + 日光晕 + 远礁；
  礁岩条带做 flood-fill 天空/海面抠除（`z3_rock_cutout.png`），只留礁岩叠在渐变上，上沿无横线。
- 水面改为**卡通手绘实色叠层**：5 层不透明色带 + 波浪咬合边 + 海底剪影 + 硬边光柱 +
  手绘焦散 + 少量粒子；去掉了玻璃渐变和低透明度倒影，水不再发透。
- **浪冠改用制作人给的形状**：`art_source/sheets/波浪.png` / `波浪2.png` → 重上色为
  `wave1_crest.png` / `wave2_crest.png`；同一朝向连续平铺，**不镜像翻面**；
  三层只靠大小/透明度分远近。原来的程序生成正弦浪线已删除。
- 制作人指示：跟随镜头的水草/珊瑚显得廉价 → `_v2_near_decor` 删除，art-preview 同款也去掉。

### 1.2 UI（B1/B2/B3/B4）

- 从 `art_source/sheets/UI参考图.png` 裁出并接入：
  - 兔子/乌龟圆形 HUD 肖像（棕框 128×128）；
  - S/A/B/C/D 圆形奖章（结算页）；
  - 干净纸面板 `paper_panel_clean.png`、纸按钮 `btn_paper.png`、金按钮 `btn_gold.png`，
    全部 9-slice；按钮的毛边框是手绘贴图，不再是程序直线。
- 菜单 LOGO 用 **ComfyUI 4x-AnimeSharp** 放大成 `logo_wordmark_4x.png`（1080×760），
  大尺寸显示不再发糊；原始 LOGO 保留。
- 状态条：深棕槽 + 斜纹填充 + 描边（`status_bar.gd` 自定义绘制，不每帧建 StyleBox）。
- 菜单：删除程序化“药水小现场”，改干净纸纤维底；面板内边距加大，按钮不再贴边/像被截断。
- 结算：改用 PanelContainer 纸面板，按钮不再掉到面板外；S/A/B/C/D 徽章接入。
- 失败页：顶部绿圆占位换成正式 `龟壳.png`。
- 字体：菜单按钮 26–32、结算表 17–18、HUD 15–19、时间 27；1600 下明显更清楚。
- 修掉 `StyleBoxTexture` 上访问 `bg_color` 的报错（tutorial 半透明面板改为按类型处理）。
- 按钮 normal/hover/pressed/focus/disabled 五态保留；中文全部 Godot 字体渲染。

### 1.3 角色动作（C1）

- 真实入口：`menu --autoplay` → `GameManager.start_race()`（真 RUNNING）→ race。
- `_capture_real_jump` 不再强制 `GameManager.state`；只等真 RUNNING，再走真实输入（切兔子 + UP）。
- 证据：14 帧 `jump_strip_real.png`、`jump_real.gif`：0 在壳上，1–5 离壳/空中，6–7 落壳，8–13 稳定。
- C2 网格蒙皮：**未做**。仍用现有 cutout 压缩 + Q 弹；不冒充“蒙皮通过”。

### 1.4 制作人追加反馈（2026-11-21 晚）

- 三格漫画之间加 0.42 s 压黑过渡；最后淡出到黑，主菜单再用同色 0.38 s 淡入。
- 开场三格漫画都换成同一张 ComfyUI 海岛图，角色/甜品摊/魔法师放在前景沙滩上；旁白加描边、移进画格。
  证据：`comic_trans.gif`、`menu_fade.gif`。
- 主菜单标题被截断/面板左边像被切：换成干净纸面板 + 内边距 44/30 + 按钮 420 宽；
  LOGO 4x 放大；截图 `menu_wood2.png`、`ui_menu_zh.png`。
- 按钮/边框像程序生成：改用制作人 UI 参考图的纸/金按钮贴图；主菜单/暂停/结算统一。
- 字体看不清：菜单/结算/HUD 字号整体上调；见 `ART-QUALITY-RESULTS.md`。
- 水太透明/像玻璃：改为实色叠层，去掉倒影与玻璃渐变。
- 浪头方向杂乱：去掉镜像翻面，全部同朝向。
- `Invalid access to property 'bg_color' on StyleBoxTexture`：`tutorial.gd` 已按类型处理，
  重跑 tutorial/menu 无该报错。
- 编辑器 `stage21_shark_pack.gd` 报找不到 `level_data.gd`：文件存在
  (`scripts/systems/level_data.gd`)，headless `stage21_shark_pack` 正常输出 ok；
  多数是编辑器项目根开成了 `D:\GAMESTUDIO` 而不是 `D:\GAMESTUDIO\TURBBIT`，或缓存未重载。

## 2. 证据索引

| 证据 | 路径 |
|---|---|
| Z1/Z2/Z3 × 1600/1920/1280 | `TURBBIT/screenshots/art_v2/final/`（9 张） |
| 三区三分辨率拼图 | `TURBBIT/screenshots/art_v2/final_contact_3x3.png` |
| 背景视差循环 | `TURBBIT/screenshots/art_v2/parallax_loop.gif`、`parallax_first_last.png` |
| 真实起跳帧条 / GIF | `TURBBIT/screenshots/art_v2/jump_strip_real.png`、`jump_real.gif` |
| UI 双语 | `TURBBIT/screenshots/art_v2/ui_menu_zh/en.png`、`ui_pause_zh/en.png`、`ui_result_zh/en.png`、`ui_fail_zh/en.png` |
| UI 1280 / 终点 / 教学 | `ui_menu_1280.png`、`ui_result_1280.png`、`ui_pause_1280.png`、`ui_finish.png`、`ui_lesson.png` |
| UI 拼图 | `TURBBIT/screenshots/art_v2/ui_contact.png` |
| 漫画格间过渡 | `TURBBIT/screenshots/art_v2/comic_trans.gif`、`comic_trans_contact.png` |
| 漫画三格海岛 | `TURBBIT/docs/reports/longrun/feel11/opening-1/2/3.png` |
| 进主菜单淡入 | `TURBBIT/screenshots/art_v2/menu_fade.gif`、`menu_fade_contact.png` |
| 新主菜单 | `TURBBIT/screenshots/art_v2/menu_wood2.png`（纸面板+纸/金按钮+4x LOGO） |
| Z1 海岛场景 | `TURBBIT/screenshots/art_v2/z1_islands.png`、`final/z1_*`、`art_source/scene/generated/z1_islands_333333.png` |
| 逐项质量结果 | `docs/reports/longrun/ART-QUALITY-RESULTS.md` |
| 素材清单 | `docs/reports/longrun/ART-ASSET-INVENTORY.md` |
| 测试/帧率/回归 | `docs/reports/longrun/ART-TEST-RESULTS.md` |
| 未做/延期 | `docs/specs/ART-DEFERRED.md` |
| QC 记录 | `LESSONS/REPORTS/qc/tbb-art-v2-bg.json`、`tbb-art-v2-ui.json`、`tbb-art-v2-anim.json`、`tbb-art-v2-reg.json` |

## 3. 状态分类（按任务书要求）

| 分类 | 项 |
|---|---|
| 已完成，并通过本轮 QC（有截图/GIF/采样/FPS 证据） | 三区背景/水面、Z1 海岛、三层视差、Z3 落日、制作人浪冠、纸面 UI、HUD 肖像、S/A/B/C/D 徽章、真实 race 起跳 |
| 已完成，但只做自检、**没有独立复检** | 起跳帧条、UI 各屏（本轮自检+截图；没有第二审查者） |
| 已完成，但仍有 minor 保留 | 浪冠同朝向平铺仍有节奏；实色水层边界仍偏规则；Z3 礁岩抠图里有少量白色高光/小孔 |
| 未完成 / 降级 | C2 网格蒙皮（用 cutout 压缩，不冒充通过） |
| 因素材/技术限制延期 | 失败页/终点页参考插画（原图太小，未上采样）；art-preview 分支未合并 |
| 仅自动化/脚本验证，未经真人体验 | 真实 race 起跳、三区画面、UI 交互；真人试玩留到制作人验收 |
| 未验证 | UI 改动 FPS 降幅 ≤5%（无改前/改后 A/B）；完整回归（有既存失败） |

## 4. 边界遵守

- 未改玩法、关卡布局、碰撞、数值、输入、角色能力。
- 未新增障碍/敌人/按键/玩法。
- 未导出、未构建、未打包、未部署、未提交 Git。
- 未改 `best.json`；原始素材只读；派生件在 `art_source/` 新目录。
- ComfyUI 全程本地：用 4x-AnimeSharp 放大 LOGO，用 Anima 生成 Z1 海岛背景；
  没有上传任何素材到外部服务。
- 石头保持现状。

## 5. 需要制作人拍板

1. 这版浪冠（制作人原形状、同朝向、不镜像）是否接受？如果还嫌重复，能否再给 1–2 个浪形。
2. 实色水层边界现在是规则波浪；要不要我用 ComfyUI 生成一张手绘水纹理做底，再叠浪冠？
3. Z3 礁岩抠图里的少量白色高光/小孔：接受为礁石反光，还是要手工补洞。
4. UI 边框/按钮我用了你 UI 参考图里的手绘贴图，LOGO 用 ComfyUI 4x 放大；这算不算“用 ComfyUI 做边框”，还是你要我重新生成一套边框？
5. C2 是否投入真正的网格蒙皮；不投入就按 cutout 版本交付并写明。
6. 失败页/终点页是否允许用 ComfyUI 4x 放大参考插画后接入。
7. 既存玩法测试失败是否另开任务修，不与本轮美术混在一起。
