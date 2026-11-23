# AI 资产清单（2026-11-21 · AI ART COMPLETION）

原始素材只读；派生件在 art_source/scene/generated/、art_source/ui/crops_v2/、assets/。
未上传素材到外部服务；未导出/构建/提交 Git。

## 背景全景（本轮核心）

| 文件 | 来源/配方 | 尺寸 | 用途 | 状态 |
|---|---|---|---|---|
| art_source/scene/generated/z1_pano.png | z1_v3_120102（Anima 同配方）→ 4x-AnimeSharp → 4096×1024 | 4096×1024 | Z1 海面全景（2026-11-21 第三轮替换） | 使用 |
| art_source/scene/generated/z1_v3_120101.png / 120102.png | Anima 4:1 同配方，seed 120101/120102 | 2048×512 | Z1 新构图候选；120102 入选 | 120102 已用，120101 备选 |
| art_source/sheets/背景.png | **制作人提供**手绘码头中景 | 1921×358 | Z2 码头主背景（第三轮起） | 使用；三份平铺为 z2_dock_3x.png |
| .../z2_dock_3x.png | 背景.png 三份平铺，接缝落在 0..88 / 1806..1920 的天空缺口 | 5763×358 | Z2 可滚动码头 | 使用 |
| .../z2_pano.png | pano2_z2_888811（同配方，seed 888811） | 4096×1024 | 旧 AI 日落/红橙码头 | **退役**（与制作人背景不一致） |
| .../z2_v3_220201/220202.png | Anima 4:1 日落码头候选 | 2048×512 | 备选 | 未用（制作人指定用 背景.png） |
| .../z3_pano.png | pano_z3_999901（同配方，seed 999901） | 4096×1024 | Z3 落日礁岸（制作人认可） | 使用 |
| .../z1_pano_alt.png | pano_z1_777701_4x | 4096×1024 | Z1 备选 | 未用（岛偏右） |
| z1_islands_111111/222222/333333/444444.png | 16:9 海岛实验 | 1536×864 | 第一版海岛 | 333333 仅主菜单背景 |
| z2_dock_555501/555502.png | 16:9 码头走廊 | 1536×864 | 备选 | 拒用（走廊透视不适合横版） |
| pano_z2_888801/888802、pano2_z2_888812 | 4:1 走廊/平台 | 2048×512 | 备选 | 走廊拒用；888812 备选 |

## 水面/浪冠

| 文件 | 来源 | 用途 |
|---|---|---|
| art_source/scene/generated/z1_water.png / z2_water.png / z3_water.png | 从对应全景的干净中段水面裁出，透视纵拉（k=1.2）；z2 去日反光并调淡 | 正常 race 的手绘图水（第三轮起） |
| art_source/scene/wave1_crest.png / wave2_crest.png | 制作人 波浪.png / 波浪2.png → 重上色 | 交界浪幕/浪冠 |
| art_source/scene/wave1_crest_z3.png / wave2_crest_z3.png | 同上，暖色 body | Z3 暖色浪冠 |
| `shaders/water_flow.gdshader` | 第二轮程序水 | **退役**：正常 race 不再创建 SubViewport/ShaderMaterial |

## 障碍：漂浮木（制作人 2026-11-21）

| 文件 | 来源 | 用途 |
|---|---|---|
| art_source/_incoming/floating_log_20261121/漂浮木障碍物/obst_log_01..04.png + 01/02.psd | 制作人微信提供的 `漂浮木障碍物.zip`（原样解压） | 原始素材，只读 |
| art_source/scene/floating_log/log_01..03_cut.png | 从 01/02/03 按 alpha 紧裁（143×593） | 游戏内浮木（按组名取 01/02/03） |
| art_source/scene/floating_log/log_04_cut.png | 从 04 紧裁（586×487，断木堆） | 备用：断木/撞击碎片，本轮未接 |

## 障碍：石头（制作人 2026-11-21）

| 文件 | 来源 | 用途 |
|---|---|---|
| art_source/_incoming/stone_20261121/石头障碍物/obst_surface_rock_01/02/04/05.psd | 制作人微信提供的 `石头障碍物.zip`（原样解压；PSD 合成层读出） | 原始素材，只读 |
| art_source/scene/stone_obstacles/rock_01_cut.png | 01 合成层按 alpha 紧裁（628×776） | HIGH_WALL 墙身/侧柱/水下基座 |
| art_source/scene/stone_obstacles/rock_02_cut.png | 02 紧裁（645×304） | SURFACE_ROCK 低平岩 |
| art_source/scene/stone_obstacles/rock_04_cut.png | 04 紧裁（814×521） | HIGH_WALL 墙楣 |
| art_source/scene/stone_obstacles/rock_05_cut.png | 05 紧裁（128×106） | 备用小块石，本轮未接 |

## UI

| 文件 | 来源 | 用途 |
|---|---|---|
| art_source/ui/crops_v2/btn_paper_trans.png | UI参考图裁切 + flood-fill 去奶油底 | 次级按钮 |
| .../btn_gold_trans.png | 同上 | 主按钮 |
| .../paper_panel_clean.png | UI参考图裁切 | 菜单/暂停/结算面板 |
| .../logo_wordmark_4x.png | ComfyUI 4x-AnimeSharp | 主菜单 LOGO |
| .../portrait_rabbit_round.png / portrait_turtle_round.png | UI参考图圆肖像 | HUD 头像 |
| .../medal_S/A/B/C/D.png | UI参考图裁切 | 结算徽章 |
| .../btn_wood/blue/gray.png | UI参考图裁切 | 备用/禁用 |
| .../btn_*_trans.png | 去底版本 | 正式按钮 |

## 字体/音频

| 文件 | 来源 | 用途 |
|---|---|---|
| assets/fonts/GuruQiuWan.ttf | 制作人 D:\Downloads\犬仓丘丸（先保存，再下载）.zip | 原字体 30.56MB |
| assets/fonts/GuruQiuWan-subset.ttf | fontTools 子集 1590 字形 / 0.87MB | 标题字体 |
| assets/audio/*.wav | 制作人 audio.zip（18 个 48kHz mono） | 音效池 |

## 未使用/拒用

- 石头障碍 zip（turbbit bro!障碍物.zip / 石头障碍物.zip）：任务书要求石头保持现状，未替换。
- Z2 走廊 16:9 / 4:1：透视不适合横版，拒用。
- 4x 面板/按钮：9-slice 边角按 72px 会挤爆按钮，正式仍用 1x 透明贴图。

## UI 图标 / 主菜单卡面（第四轮，制作人 sheets）

| 文件 | 来源 | 用途 |
|---|---|---|
| art_source/ui/generated/icon_bubble.png | `sheets/气泡.png` 边界 flood-fill 去白底，紧裁 44×43 | HUD 氧气 3 颗 |
| art_source/ui/generated/icon_fist.png | `sheets/力气.png` 去白底，紧裁 55×58 | HUD 体力 3 颗 |
| art_source/ui/generated/menu_badge.png | `sheets/UI参考图2.png` A 区“兔子举龟”卡面，圆角遮罩 126×164 | 主菜单中央场景 |
| `sheets/波浪.png`（不直接平铺） | 启动时取 alpha 上缘曲线 `_wave_profile` | 水线连续起伏 |
| `sheets/UI参考图2.png` C/E/B/D/F/G | 参考图拼贴 | 未接：开场漫画/结算失败/图标/乌龟表情/场景/装饰 |


## 第五轮水面/障碍

| 文件/实现 | 来源 | 用途 |
|---|---|---|
| `generated/waterline_near.png` | 由 `波浪.png` 上缘平滑成高分辨率 alpha | 连续水线形态 |
| `generated/z1/z2/z3_waterline.png` | 对应水纹理顶部 80 px + 水线 alpha + 白泡沫边 | 三区连续水面 |
| `race._draw_octopus_wall` | 程序分段触手 | HIGH_WALL 第一阶段动物化 |
| `race._draw_plain_rock`（河豚） | 程序绘制 | SURFACE_ROCK 第一阶段动物化 |
| `race._draw_clam_gate` | 程序绘制 | DIVE_GATE 第一阶段动物化 |


## 第六轮 ComfyUI 资产

| 文件 | 工作流/来源 | 尺寸 | 状态 |
|---|---|---|---|
| `generated/poison_tentacle.png` | Anima base + qwen CLIP/VAE + cartoony/outlined LoRA；seed 120201；白底抠除 | 789×1008 | HIGH_WALL 墙身 |
| `generated/poison_bubble.png` | 同上；seed 220202；白底抠除 | 651×673 | HIGH_WALL 墙楣 |
| `ui/generated/space_keycap.png` | 同上；seed 320303；从 AI 键盘裁宽空格键 | 200×52 | HUD SPACE |


## 第六轮 ComfyUI 第二批

| 文件 | seed | 用途 | 状态 |
|---|---:|---|---|
| generated/pufferfish.png | 420401 | SURFACE_ROCK | 使用 |
| generated/clam.png | 420402 | DIVE_GATE | 使用 |
| generated/crab.png | 420403 | LOW_BEAM | 使用（整只蟹） |
| generated/dialog_frame.png | 420404 | 教学对话框 9-slice | 使用 |
| generated/rage_bar.png | 420406 | 失控条 | 未用（108×18 下过细） |
| tbb_hud_card_01_00001_.png | 420405 | HUD 卡片 | 未用（AI 画成圆卡） |
