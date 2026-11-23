# TURBBIT 统一收口（2026-11-22 晚）

## 失控条
- 从 `art_source/sheets/失控条.png` 拆出两层：
  - `art_source/ui/generated/imbalance_slot.png`：空槽/金属奶油外框。
  - `art_source/ui/generated/imbalance_fill.png`：灰度填充层，运行时按状态色染色。
- `status_bar.gd` 同时绘制空槽和裁剪填充；两个角色卡都用这一条。
- 条内有三格分隔线，填充不会盖住外框。

## 三格资源 / 欠债
- 氧气和体力仍是三格图标；空槽有常驻底盘，空格会亮红色外圈（只在接近空格时）。
- 体力欠债：三格下方有红色底边；暂停第 8 页解释欠债。
- 暂停第 8 页中文（实际运行已截图）：
  “他头顶三颗气泡是氧气，我这边三格拳头是体力。掉到最后一格会闪红，别等全空。我潜到体力空了还按 ↓ 就是欠债：上限被吃掉、回得更慢，欠满 25 就只能先浮上来；上水面或吃海藻才还债。”
- 英文版同步写在 `Locale` 的 `pause.help_page_8`。

## 底部提示文字
- 所有底部提示（兔子喊话、事故、教学、按键提示）统一用 `Locale.heading_font` 特殊字体。
- 字色深、4 px 奶油描边，不加背景；最小字号提高到 22。
- 实测截图里“别硬顶！先换人！”清楚可读；“我被魔法拽回来了！”走同一路径。

## 水面
- 删除水面上的白色小鼓包（浪冠多边形），只保留有厚度的手绘泡沫带和起伏。
- 水线采样从 400 点降到 260 点，并缓存每帧时钟，减少连续下潜时的计算量。

## 控制标记 / 受击
- 去掉角色头顶的黄色下指箭头；保留脚下**琥珀金符文环**（更饱和，带短符文刻度）。
- 紫色魔法水滴已删除：制作人反馈不合适，不再有肩侧漂浮物，也不再加载水滴/噪声贴图。
- 受击保留原有顿帧（兔子 50 ms / 乌龟 90 ms），并改为更短更柔的本体闪：红 40 ms + 白 60 ms，峰值混色约 0.5。
- 闪色按 `_hit_flash_who` 分开：兔子被撞只染兔子，乌龟被撞只染乌龟，另一个保持原色。

## 角色配色 / 教学龟壳
- `cutout_rig.modulate = (1.22, 1.20, 1.12)`，不靠法线打光。
- 兔子 `skin_whiten=0.44`：只提低饱和毛色，红色头带保留；现在毛色更接近 UI 参考图的暖白。
- 乌龟 `shell_lift=0.82`：绿色壳/皮肤提亮到 UI 参考图的浅绿，棕色壳沿和眼睛不动。
- 教学对话框的龟壳头像改为从 `UI参考图.png` 裁出的 `art_source/ui/crops_v2/tutorial_shell.png`；旧程序龟壳只做失败兜底。

## 水面障碍 / 手感
- `SURFACE_ROCK` 的视觉锚点改为浪线：河豚身体中心在浪线下方约 5 px，随浪上下和轻微倾斜；浮标/浮木也走同一套浪线 offset。
- `SURFACE_ROCK` 判定带改为 `y=204, h=52`（装载 +34），对准河豚可见上半身；兔子接触即中（`stage91` PASS），乌龟壳仍从带下方过。
- 判定 inset 收紧：兔子 0.5 px、乌龟头 0.5 px、乌龟 body 1 px；兔子下蹲体 32×24 继续直接参与碰撞，等美术下蹲动画接入。
- 巨型触手顶端改为直接对齐 `HIGH_WALL` 墙身判定上沿，去掉原先 34 px 的空白带；气泡仍在墙楣。
- 墙楣与触手之间的安全窗加入一串很淡的上升气泡，读作“从这里往上过”，不再靠猜。
- 触手/气泡沿用现有生成图，没有为手感问题重新堆新素材；这一轮优先修坐标和判定。

## 兔子落水 BUG
- `RABBIT_WATER` 期间不再走自动回壳：换几次 SHIFT、乌龟自己开过去，都不会把兔子拉上壳。
- 只有壳真的碰到兔子，或玩家按 SPACE 追近后碰到，才完成救援。
- 新增 `stage86_water_shift`：180 帧反复 SHIFT，兔子保持 `FALLING_WATER`，`mount` 不进 `RIDING/RESCUING`，PASS。

## Z3 / 鲨群
- Z3 的上下移动箱子（rock8/9/10/11/12）全部换成 `buoy`；GROUPS 中已无 `drift_crate` 身份。
- Z2 的默认 `SURFACE_ROCK` 也从 `mooring_pontoon` 改成 `buoy`，木浮台/小车不再出现；证明图 `docs/reports/readability/z2-surface-rock.png`。
- 鲨群三拍缩短：预警 0.90/0.90/1.10 s，安全间隔 0.60 s，单体撤退 0.40 s，末拍收尾 0.35 s。
- `rock8` 从 35672.8 移到 36600，`gate6/log5/bird6` 同步 +600；实测鲨群结束后到 rock8 还有 **576 px（约 2.2 s）**，`stage89_pack_gap` PASS；`stage21_shark_pack` 全部 ok。

## 性能
- `race._art_texture` 优先 `load()` 已导入纹理，并按路径静态缓存；`cutout_rig` 角色图同样缓存。
- 菜单空闲时逐帧预热 race 的 41 张图；不再第一次进比赛一次解码 1.7 s。
- 实测 `stage88`：预热 450.8 ms（分 41 帧），race 首次加载 **349.2 ms**（冷启动 1727.9 ms），第二次 85.6 ms。
- `_wave_offset` 每帧只取一次时钟；冲量只影响 240 px 内的水面顶点。
- `stage82` 连续下潜：**106.1 FPS**，max_frame_ms **21.6**，PASS。

## 网页试玩
- 腾讯云：**https://turbbit-bro-d9g2a2xh1229108f2-1463989963.tcloudbaseapp.com/20261122d/**
- 首次打开有 CloudBase 测试域名提示：等 3 秒点“确定访问”。
- 此目录直接读同目录资源，不依赖旧 gh-pages CDN；PCK 74 MB，WASM gzip 约 10 MB。

## 验收
- QC `tbb-final-polish-1122`：8/8 pass；`tbb-color-shell-1122`：5/5 pass。
- `stage80_nine_probe` PASS；`stage56_pause_help` PASS；`stage82` PASS；`stage84` PASS；`stage86` PASS；`stage88` 数据见上；`stage89_pack_gap` PASS；`stage90_control_fx`（现仅测受击）PASS；`stage21_shark_pack` 全部 ok。
- 配色/失控条/龟壳/受击证据：`docs/reports/readability/COLOR-SHELL-2026-11-22.png`
- 受击分开：`docs/reports/readability/hit-flash-rabbit.png`、`hit-flash-turtle.png`
- 最终四联图：`docs/reports/readability/FINAL-CHECK-2026-11-22.png`
- HUD 细节：`docs/reports/readability/HUD-UI-2026-11-22.png`
- 水面近看：`docs/reports/readability/waterline-final.png`
- 暂停第 8 页：`screenshots/pause_help_8.png`

## 还没动
- `stage8_obstacle_identity` / `stage9_runtime_identity` 仍有旧数据问题（54/55 组、Z2 的 `rock4/rock5` 显式 `sea_rock`、部分 locale key 缺失），本轮没有顺手改关卡数量/旧身份表。
