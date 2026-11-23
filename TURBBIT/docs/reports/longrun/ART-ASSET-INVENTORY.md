# TURBBIT 美术素材清单（2026-11-21 · ART-V2）

原始素材只读，未覆盖。所有派生件写入 `art_source/` 新目录，可回滚。
本轮**没有** AI 生成新图、没有下载新素材、没有上传任何素材到外部服务。

## 1. 新派生件（本轮）

| 文件 | 来源 | 原尺寸 / 处理 | 用途 | 审核 |
|---|---|---|---|---|
| `art_source/ui/crops_v2/portrait_rabbit_round.png` | `art_source/sheets/UI参考图.png` 裁 (1423,59)-(1483,119) | 60×60 → 圆形 alpha + 棕描边 → 128×128 | HUD 兔子头像 | 通过：与参考图一致，圆框干净 |
| `art_source/ui/crops_v2/portrait_turtle_round.png` | 同上 裁 (1423,121)-(1483,181) | 60×60 → 圆框 → 128×128 | HUD 乌龟头像 | 通过 |
| `art_source/ui/crops_v2/medal_S.png` | 同上 裁 S 徽章中心 (1502,447) 半径 30 | 60×60 → 圆形 → 128×128 | 结算 S 徽章 | 通过 |
| `art_source/ui/crops_v2/medal_A.png` | 同上 中心 (1564,447) | 同上 | 结算 A 徽章 | 通过 |
| `art_source/ui/crops_v2/medal_B.png` | 同上 中心 (1628,447) | 同上 | 结算 B 徽章 | 通过 |
| `art_source/ui/crops_v2/medal_C.png` | 同上 中心 (1532,522) | 同上 | 结算 C 徽章 | 通过（边缘极细裁切） |
| `art_source/ui/crops_v2/medal_D.png` | 同上 中心 (1594,522) | 同上 | 结算 D 徽章 | 通过（边缘极细裁切） |
| `art_source/ui/crops_v2/paper_panel_big_opaque.png` | 同上 裁 (1157,404)-(1303,488) | 146×84，alpha 置 255 | 菜单/暂停/结算/失败面板 9-slice | 通过；纯色不透明，避免底图透出横带 |
| `art_source/scene/wave1_crest.png` | `art_source/sheets/波浪.png` → `scene/wave1_seamless.png` 重上色 | 500×164，body 映射到水面色标，保留白浪冠 | 水面近/远浪冠 | 通过：浪冠形状=制作人原图 |
| `art_source/scene/wave2_crest.png` | `art_source/sheets/波浪2.png` → `scene/wave2_seamless.png` 重上色 | 369×87，同上 | 水面近浪冠 | 通过 |
| `art_source/scene/z3_rock_cutout.png` | `art_source/scene/z3_rock.png` flood-fill 去天空/海面 | 1520×160，只留礁岩，alpha 透明背景 | Z3 中景礁岩（叠在落日渐变上） | 通过；少量白色高光/小孔保留 |
| `art_source/scene/generated/z1_islands_333333.png` | ComfyUI 本地 Anima：`anima-base-v1.0` + `qwen_3_06b_base` + `qwen_image_vae`；LoRA `_external_anima/cartoony_anime_anima_v1` 0.7 + `outlined_anima_v1` 0.35；er_sde / 30 步 / cfg 4；seed 333333 | 1536×864；提示词“wide flat cartoon ocean background, large distant island with green hills and palm trees, smaller rocky islets, pale blue sky, small clouds, thick clean outlines, no characters/buildings/text” | Z1 天空盒（显示 1600×900，地平线对齐水线 300）+ 开场三格漫画背景 | 通过：风格与角色同族；无文字/城市/码头 |
| `z1_islands_111111/222222/444444.png` | 同配方其他 seed | 1536×864 | 备选 | 111111/222222 云太大、岛太小；444444 岛太近；未采用 |

## 1.1 UI 贴图（制作人追加反馈后）

| 文件 | 来源 | 处理 | 用途 |
|---|---|---|---|
| `art_source/ui/crops_v2/paper_panel_clean.png` | UI参考图 (508,56)-(684,122) | 176×66 | 菜单/暂停/结算/失败纸面板 9-slice |
| `art_source/ui/crops_v2/btn_paper.png` | 同上 | 176×66 | 次级按钮 9-slice |
| `art_source/ui/crops_v2/btn_gold.png` | UI参考图 (508,145)-(684,190) | 176×45 | 主按钮（开始/继续/再玩）9-slice |
| `art_source/ui/crops_v2/btn_wood.png` | UI参考图 (698,68)-(818,122) | 120×54 | 备用木质按钮 |
| `art_source/ui/crops_v2/btn_blue.png` | UI参考图 (698,135)-(818,185) | 120×50 | 备用蓝色按钮 |
| `art_source/ui/crops_v2/btn_gray.png` | UI参考图 (698,255)-(818,292) | 120×37 | 禁用按钮 |
| `art_source/ui/crops_v2/logo_wordmark_4x.png` | `logo_wordmark_cut.png` → ComfyUI `4x-AnimeSharp` | 270×190 → 1080×760，alpha 用原图遮罩还原 | 主菜单 LOGO（显示 390×282） |
| `paper_panel_clean_4x/btn_gold_4x/btn_paper_4x` | 同上 ComfyUI 4x | 704×264 / 704×180 | **已生成但未用于 9-slice**：4x 边角按 72px 绘制会把按钮边挤爆，正式仍用 1x 贴图 |

## 2. 复用（未改动）

| 文件 | 原尺寸 | 用途 |
|---|---|---|
| `art_source/scene/z1_beach.png` | 1520×336 | Z1 中景条带（海滩/城镇） |
| `art_source/scene/z3_rock.png` | 1520×160 | Z3 中景条带（礁岩） |
| `art_source/sheets/背景.png` | 1921×358 | Z2 中景条带（码头/天空） |
| `art_source/scene/wave1_seamless.png` / `wave2_seamless.png` | 500×164 / 369×87 | 浪冠重上色的底图；仍保留 |
| `art_source/scene/dock_crop.png` | 1921×278 | 不再用于 Z2 主背景（改用完整 背景.png），保留 |
| `art_source/turtle/龟壳.png` | 396×378 | 失败页顶部“够不着的壳” |
| `art_source/rabbit/*`、`art_source/turtle/*` | 396×378 | 现有 cutout 角色（动画） |

## 3. 代码改动（只动表现/取证）

| 文件 | 改动 |
|---|---|
| `scripts/race.gd` | 新增 `_draw_world_v2` 全套背景/水面；Z2 占位色块节点不再显示；浪冠改制作人形状；删除跟随镜头的水草/珊瑚；新增 `--capture-parallax` / `--capture-fps`；真实起跳 capture 不再强制 state |
| `scripts/ui/ui_theme.gd` | 面板/按钮改用纸面+纸/金按钮 9-slice；五态保留 |
| `scripts/ui/hud.gd` | 面板不透明；状态方格与字号上调 |
| `scripts/ui/status_bar.gd` | 深棕槽 + 斜纹填充 + 描边 |
| `scripts/ui/bro_portrait.gd` | 兔子/乌龟改参考图圆肖像；鲨鱼保留手绘 |
| `scripts/menu.gd` | 删除程序化药水小现场；4x LOGO；进菜单 0.38 s 淡入；`--capture-fade` |
| `scripts/ui/opening_comic.gd` | 三格之间 0.42 s 压黑过渡；最后淡出；`--capture-transition` |
| `scripts/result.gd` | PanelContainer 纸面面板；S/A/B/C/D 徽章图；表格字号上调 |
| `scripts/fail.gd` | 顶部绿圆占位改正式龟壳图 |
| `scripts/test/tutorial.gd` | 修 `StyleBoxTexture` 上访问 `bg_color` 的报错 |
| `scripts/autoload/locale.gd` | 仅新增 `--lang=zh|en` 取证覆盖（不写玩家设置） |

## 4. 拒用 / 未用

- ComfyUI 海藻/珊瑚：制作人要求跟随镜头的水草删掉；本轮未再使用。
- 参考图里的失败插画（兔/龟水下）：原图仅约 215×140，直接铺满会糊；未上采样，故未接入。
- `UI参考图.png` 的终点场景插画：约 440×140，铺满 1080p 会糊；未上采样，故未接入。
- 石头：按制作人要求保持现状，未重画/未改碰撞。
