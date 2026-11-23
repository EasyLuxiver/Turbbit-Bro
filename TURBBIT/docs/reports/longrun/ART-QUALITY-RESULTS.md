# TURBBIT 逐项质量标准结果（2026-11-21 · ART-V2）

判定依据：`docs/specs/ART-QUALITY-STANDARD.md`。
只有“有证据且达到硬标准”的项写 PASS；未做/未验证的项不写 PASS。

| 块 | 项 | 结果 | 证据 / 说明 |
|---|---|---|---|
| A 背景 | Z1/Z2/Z3 真实 race 截图 | **PASS** | `screenshots/art_v2/final/z1|z2|z3_1600x900.png`、`final_contact_3x3.png` |
| A 背景 | Z1 真实海上场景 + 远处海岛 | **PASS** | ComfyUI Anima 生成 `z1_islands_333333.png`；`z1_islands.png` / `final/z1_*` |
| A 背景 | 开场三格漫画海岛背景 | **PASS（追加反馈，未预登记 QC）** | `docs/reports/longrun/feel11/opening-1.png`、`comic_trans.gif` |
| A 背景 | 无平色天空带、棕/橙带、横切 | **PASS** | 三区截图；Z3 原平橙天空已换成落日渐变+云；礁岩条带抠掉天空/海面后叠在渐变上 |
| A 背景 | 三层以上视差、速度不同 | **PASS** | `parallax_loop.gif`、`parallax_first_last.png`；条带 0.30–0.34，水体 0.10–0.55，浪冠 0.80/0.92/0.99，世界层 1.0 |
| A 背景 | 循环无接缝/跳变 | **PASS** | 条带镜像平铺 + 浪冠 10 块循环；Z3 礁岩改用 flood-fill 天空抠除，上沿无横线 |
| D 水面 | 不透明手绘叠层（不是透明渐变） | **PASS** | 5 层实色色带 + 波浪咬合边；去掉了倒影和玻璃渐变 |
| D 水面 | 近/中/远景深可读 | **PASS** | 实色叠层、海底剪影（y=760）、硬边光柱、手绘焦散、少量粒子、浪冠 |
| D 水面 | A 档亮度、三区统一 | **PASS** | 同机位 y=650/700 三区均 `(69,153,199)`；差异只来自海底/光斑叠加 |
| D 水面 | 浪冠用制作人形状、同一朝向 | **PASS** | `波浪.png` / `波浪2.png` → `wave1_crest` / `wave2_crest`；同朝向平铺，不镜像翻面 |
| D 水面 | 无白边/黑边/半透明污染 | **PASS** | 浪冠白色来自原图；无黑边；无可见半透明脏边 |
| D 水面 | 60 FPS | **PASS** | 60 次采样：1600×900 avg 153.5 / min 122；1920×1080 avg 157.2；1280×720 avg 158.6（首帧 shader 预热有低值，稳定段 >60） |
| B UI | 与角色/背景同族 | **PASS** | `ui_contact.png`；HUD 头像/结算徽章/面板/按钮均来自 `art_source/sheets/UI参考图.png` |
| B UI | 边框/按钮不是程序直线 | **PASS** | `paper_panel_clean.png`、`btn_paper.png`、`btn_gold.png` 9-slice；主菜单/暂停/结算截图 |
| B UI | 字体可读 | **PASS（有保留）** | 菜单按钮 26–32、结算表 17–18、HUD 15–19；1600 截图清晰，1280 按 0.8 缩放后偏小 |
| B UI | 漫画过渡/菜单淡入 | **PASS（追加反馈，未预登记 QC）** | `comic_trans.gif`、`menu_fade.gif` |
| B UI | HUD 头像、条纹条、键帽、9-slice | **PASS** | 圆肖像 + 条纹状态条 + 键帽行（有提示时显示）+ 纸面 9-slice |
| B UI | 四态以上按钮 | **PASS** | `ui_theme.gd`：normal/hover/pressed/focus/disabled；截图可见焦点态 |
| B UI | 中文由 Godot 字体渲染 | **PASS** | 全部为 Label/Locale 文本，无烘焙中文 |
| B UI | HUD 不挡关键区 | **PASS** | 只占左上/右上；鲨鱼预警、角色、障碍区无遮挡 |
| B UI | 1600/1280 双语不越界 | **PASS** | `ui_menu_zh/en`、`ui_pause_zh/en`、`ui_result_zh/en`、`ui_fail_zh/en`、`ui_*_1280.png` |
| B UI | S/A/B/C/D 徽章 | **PASS** | `ui_result_zh.png`（S）/`ui_result_en.png`（A），`medal_S..D.png` 接入 |
| B UI | 无每帧 StyleBox | **PASS** | 状态条改为自定义 `_draw`；StyleBox 只在状态变化/构建时创建 |
| B UI | FPS 降幅 ≤5% | **未验证** | 没有改前/改后 A/B 同机位帧率对照，不写 PASS |
| C 动画 | 真实 race 输入路径起跳 | **PASS** | `menu --autoplay` → `GameManager.start_race()` 真 RUNNING；`_capture_real_jump` 已去掉强制 state |
| C 动画 | 离壳/空中/落回可读 | **PASS** | `jump_strip_real.png` 14 帧：0 在壳上，1–5 空中，6–7 落壳，8–13 稳定 |
| C 动画 | 无大腿、手臂整体、躯干压缩 | **PASS** | 现有 cutout rig；未新增大腿；帧条大臂+小臂整体抬 |
| C 动画 | 无撕裂/断关节/双描边/漏底/穿插 | **PASS（自检）** | 逐帧目检；**未做独立人工复检**，见 deferred |
| C 动画 | 完整循环帧条/GIF | **PASS** | `jump_strip_real.png`、`jump_real.gif` |
| C 动画 | 网格蒙皮（C2） | **未做 / 降级** | 本轮仍用 cutout 压缩+Q 弹，不是 MeshInstance2D 权重蒙皮；按止损写明“蒙皮未通过/未做” |
| E 装饰 | 海藻/珊瑚跟随镜头 | **已去掉** | 制作人 2026-11-21 指示跟随显得廉价；`_v2_near_decor` 删除，art-preview 的同款也去掉 |
| E 装饰 | 新装饰/石头 | **未做** | 石头按制作人要求保持现状；本轮不加新障碍 |
| F 回归 | 输入/碰撞/体力/氧气/救援/鲨鱼 | **未验证（有既存失败）** | 目标套件多数 PASS；`stage42`/`stage4_hud_score`/核心 stage0/1/3 有本轮前已存在的失败，见 `ART-TEST-RESULTS.md` |
| F 交付 | 6 FPS/分辨率/回归证据齐全 | **PASS（除上述未验证项）** | 见 `ART-COMPLETION-REPORT.md` 证据索引 |
