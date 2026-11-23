# 第六轮：ComfyUI 障碍、角色动画、切换反馈、动态水面

日期：2026-11-22
模式：按任务书连续执行。未改玩法答案/触发条件/碰撞范围/数值；未导出/构建/部署/Git。

## 1. ComfyUI 生产记录

工作流（本地 ComfyUI 127.0.0.1:8188）：

- UNET `anima-base-v1.0.safetensors`
- CLIP `qwen_3_06b_base.safetensors`（stable_diffusion）
- VAE `qwen_image_vae.safetensors`
- LoRA `_external_anima\cartoony_anime_anima_v1.safetensors` 0.75
- LoRA `_external_anima\outlined_anima_v1.safetensors` 0.45
- KSampler `er_sde` / `simple` / 30 steps / cfg 4

| 资产 | seed | 尺寸 | 结果 | 接入 |
|---|---:|---|---|---|
| `tbb_tentacle_01_00001_.png` → `poison_tentacle.png` | 120201 | 1024² | 紫色巨型触手、吸盘、卷尖、水花底；白底已抠 | HIGH_WALL 墙身 |
| `tbb_poison_bubble_01_00001_.png` → `poison_bubble.png` | 220202 | 1024² | 半透明毒气泡、绿紫、内部颗粒；白底已抠 | HIGH_WALL 墙楣 |
| `tbb_space_keycap_01_00001_.png` → `space_keycap.png` | 320303 | 768×384 | AI 键盘图里裁出的宽空格键；白底已抠 | HUD SPACE 键帽 |

筛选：触手/气泡第一版即合格；空格键整张不可用，只裁宽空格键（200×52）使用；文字仍由 Godot 绘制。
未直接使用任何 AI 多帧序列；不稳定的帧不接入。

## 2. 障碍美术

| 障碍 | 当前 | 状态 |
|---|---|---|
| HIGH_WALL | ComfyUI 毒触手（墙身）+ 毒气泡（墙楣），程序轻微摆动/漂浮 | **PASS（第一版）** |
| SURFACE_ROCK | 程序河豚 | **临时素材**（等 ComfyUI/画师） |
| DIVE_GATE | 程序巨蚌 | **临时素材** |
| LOW_BEAM | 木梁（未换蟹钳） | DEFERRED |
| 鲸尾/鳄鱼/鳗鱼嘴 | 未接 | DEFERRED |

保持原判定/窗口：HIGH_WALL 墙楣 86/16/30、墙身 236/250/30、跳跃窗口 102..236 未改。
证据：`screenshots/art_v2/stone_wall1.png`（触手+气泡）、`stone_rock2.png`（河豚）、`clam_z3b.png`（巨蚌）。

## 3. 角色动画矩阵（现有拆件）

| 角色 | 动作 | 状态 | 实现/原因 |
|---|---|---|---|
| 兔子 | 待机呼吸/耳朵/重心 | PASS | `_drive_state`：呼吸 scale、头摆、身体 bob |
| 兔子 | 跑动腿交替 | PASS | 骑乘且未下潜时腿/臂交替、身体起伏 |
| 兔子 | 起跳/空中收腿 | PASS | 跳跃姿态 + 腿收 + 手臂 |
| 兔子 | 落地压缩回弹 | PASS | 现有 spring squash + dip |
| 兔子 | 二段跳明显区别 | DEFERRED | 拆件没有独立二段跳姿态；需画师关键帧或新骨骼 |
| 兔子 | 受击后仰 | PASS | STUNNED/PASSED_OUT 后仰/垂臂 |
| 乌龟 | 待机/头部起伏 | PASS | 头/颈/鳍/尾 + 身体 bob |
| 乌龟 | 水面游泳划水 | PASS | 鳍/尾随速度加快，头部起伏 |
| 乌龟 | 下潜 | PASS | 鳍收拢、壳倾斜、身体下沉 |
| 乌龟 | 水下游泳 | PASS | 持续划水，不是静态平移 |
| 乌龟 | 出水 | PASS | 现有水花 + 身体回弹/上浮 |
| 乌龟 | 受击 | PASS | 头部/身体反应（沿用事故反馈） |
| 两者 | 切换瞬间姿态反馈 | PASS | HUD 卡片高亮/回弹 + 角色周身星点 |

说明：这是 rig 程序动画，不是手绘序列帧；矩阵里的 PASS 只代表“现有拆件下可读、可运行”，不等于画师级最终动画。

## 4. 角色切换反馈

- HUD：当前角色卡片 **金色 3 px 边框 + 亮底**；非当前卡片压暗；头像切换时 1.16 缩放回弹；切换后持续显示。
- 角色：换人瞬间 10 个金色四角星向外散开 0.55 s；删除常驻黄色整圈；不写角色名。
- GIF：`screenshots/ai_art_completion/switch_a.gif`（兔→龟）、`switch_b.gif`（龟→兔）。
- 证据：`screenshots/art_v2/hud_active.png`、`switch_sparkle2.png`。

## 5. 水面动态

- 高分辨率连续水线：`z1/z2/z3_waterline.png`，从水纹理顶部 80 px + 波浪 alpha + 白泡沫边；浪谷 300、浪峰约 276。
- 颜色来自水纹理本身，不另铺色带；无阶梯、无断浪、无平铺浪冠接缝。
- 动态：横向慢漂 + 2 px 呼吸；角色入水有水花/涟漪（现有）；区域色彩保留。
- **未使用 Shader 做 UV 流动**；目前是程序漂移 + 高分辨率条带。任务书要求的 Shader 对照测试 **DEFERRED**；三层独立条带也 **DEFERRED**（保留近景条带 + 水纹理涟漪，避免多条白线）。
- 证据：`r7_z1/z2/z3_1600x900.png`、`r7_*_1920x1080.png`、`r7_*_1280x720.png`。

## 6. 阴影：下潜后消失

- `_draw_contact_shadows` 对兔子/乌龟分别计算 `position.y - surface_ref()` 深度；阴影 alpha 随深度淡出，完全水下不再画椭圆影。
- 码头上保留暖棕接触影；水面保留柔和影；入水改水花/涟漪。
- 代码验证：race 场景 0 SCRIPT ERROR；未新增专门截帧，标记为 **实现完成、视觉证据待补**。

## 7. 空格 UI / K 提示 / 底部文字

- `space_keycap.png`（ComfyUI 键盘裁出的宽空格键）接入 SPACE 键帽；文字由 Godot 绘制。
- K 跳过在龟壳对话框右侧，小键帽 + 跳过，可点，键盘 K 保留；白色字 + 深色描边。
- 底部反馈文字保留 1 px 投影、无重复 Label；HUD 纸卡无 2 px 重影（前轮修复）。
- 证据：`tutorial-step1-1920.png`、`tutorial-step3-1920.png`、`pause_tri.png`。

## 8. 其他

- 浮木前青色 `dive_here`/箭头/重复水下箭头删除。
- Z2 整排建筑倒影删除；Z2 背景仍是画师原图，未重画。
- 结算页压缩，按钮固定底部；音效整体 -4 dB，潜水/上浮 -10 dB。
- 区域过场浪幕用水色，只有浪冠/泡沫白。

## 9. 测试

- 编辑器/导入：0 条 Godot 报错（`error_scan_round7.log`）。
- 三区 1600×900：165 / 165 / 165 FPS（`fps_round7.log`）。
- `menu_v2_probe` 15/15、`stage13_tutorial_flow` 9/9、`stage56`、`stage65`、`stage4_hud_layout` PASS。
- 三分辨率截图：`r7_*_1600x900/1920x1080/1280x720.png`。
- 旧文案断言仍 FAIL（如 `stage7_food_readability`），未改测试判据。

## 10. Godot 报错

本轮**未出现 Godot 报错**：编辑器 0 条，主菜单/race/tutorial 0 条 SCRIPT ERROR。没有可逐字引用的最后两处报错；如制作人那边仍有两个，请贴原文。

## 11. 制作人待验收 / 未完成

- HUD 小卡、对话框、失控条仍是纸面，不是 ComfyUI/画师手绘底材；下一项。
- 河豚/巨蚌为程序临时素材；蟹钳、鲸尾、鳄鱼、鳗鱼嘴未接。
- 兔子二段跳姿态、手绘序列帧 DEFERRED；角色动画是 rig 程序动画。
- 水面 Shader UV 流动、三层独立条带 DEFERRED；当前是连续条带 + 漂移/呼吸。
- 碰撞 rect/潜水深度未改；如仍“看过了却撞”，需要批准单点改判定。
- 水下阴影淡出已实现，但未单独截帧；建议下一轮补兔子/乌龟各一张下潜证据。
- Z2 长赛段重复感仍在；模块化计划未执行。
- 不自行进入下一轮大规模美术制作；停在制作人验收点。

## 12. 追加完成（02:43 后的连续执行）

### ComfyUI 第二批（seed 420401–420406）

| 资产 | seed | 结果 | 接入/筛选 |
|---|---:|---|---|
| `pufferfish.png` | 420401 | 橙色刺豚，白底已抠，795×778 | SURFACE_ROCK；已放大到 118 px 高 |
| `clam.png` | 420402 | 开壳巨蚌，白底已抠，735×806 | DIVE_GATE；显示 230 px 高 |
| `crab.png` | 420403 | 整只红蟹（不是单钳），白底已抠，910×864 | LOW_BEAM；只画在主梁，不画反潜段 |
| `dialog_frame.png` | 420404 | 奶油纸 + 木角钉手绘对话框，988×492 | 教学对话框 9-slice |
| `hud_card`（圆卡） | 420405 | AI 画成圆徽章，不是横卡 | **FAIL/不接**，HUD 卡片保留奶油卡 |
| `rage_bar.png` | 420406 | 细黑边空条；108×18 下填充太细、像空条 | **FAIL/回退**，失控条恢复原稳定版 |
| `space_keycap.png` | 320303 | 从 AI 键盘裁出宽空格键 | HUD SPACE |

### 动画/反馈补完

- 兔子：待机呼吸/跑动腿交替/跳跃收腿/落地回弹/受击；二段跳独立姿态仍 DEFERRED。
- 乌龟：待机/游泳划水/下潜收鳍/水下划水/出水/受击；均为 rig 程序动画。
- 切换：HUD 金框/亮底/1.16 回弹 + 角色 10 个金色四角星；黄圈删除。GIF：`switch_a.gif`、`switch_b.gif`。
- 水下阴影：按深度淡出，完全水下不画椭圆影；单独截帧仍待补。
- 水面：连续条带 + 漂移/呼吸 + 角色附近涟漪/下潜气泡；Shader UV 流动 **DEFERRED**，未硬上。
- 浮木前小蓝字/方向箭头：`_draw_z3_warning` 对 FLOATING_LOG 直接返回，`current_log` 世界提示块删除；截图 `clam_ai_z3c.png` 已无蓝字。

### 最终测试

- 编辑器：0 条 Godot 报错（`error_scan_round8.log`）。
- 三区 1600×900：165 / 165 / 165 FPS（`fps_round8.log`）。
- `menu_v2_probe` 15/15、`stage13` 9/9、`stage56`、`stage65`、`stage4_hud_layout` PASS。
- 三分辨率：`r8_*_1600x900/1920x1080/1280x720.png`。
- `best.json` 保持 `296.63 / -1 / 54`。
- 旧文案断言仍 FAIL，未改测试判据。

### 最终未完成

- HUD 小卡、失控条的 ComfyUI 底材未通过质量门槛（圆卡/细空条），保留原版并标 FAIL；对话框与空格键已接。
- 鲸尾、鳄鱼、鳗鱼嘴未接；蟹钳实际是整只蟹，已作为 LOW_BEAM 第一版。
- 兔子二段跳姿态、手绘序列帧 DEFERRED。
- 水面 Shader UV 流动、三层独立条带 DEFERRED。
- 碰撞 rect/潜水深度未改；水下阴影截帧待补。
- 不进入下一轮大规模美术。
