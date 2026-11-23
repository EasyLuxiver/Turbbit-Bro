# 画面问题复查表（2026-11-21 · 第二轮）

逐条对应制作人反馈；有实际运行证据的才写 PASS。

| 问题 | 处理 | 结果 | 证据 |
|---|---|---|---|
| 最上面水线是静态的 | 水体改 SubViewport 着色器，水线用噪声+正弦做边缘动画；浪冠层加时间漂移和上下 bob | **PASS** | `clean_z1.png`、`z1_1600x900.png`、`parallax_loop.gif` |
| 水下线条像程序生成 | 删掉正弦焦散/规则色带；着色器用噪声位移做 3 条流动水线，低密度 | **PASS（有保留）** | `clean_z1.png`；仍不是手绘纹理，手绘层已进美术清单 |
| 水面太脏 | 去掉密集 fbm 斑驳/大块焦散；改干净三段实色 + 极淡流动线 | **PASS** | `clean_z1/z2/z3.png` |
| 背景的树太低、被挡住 | Z1 全景基准从 -170 改 -290，让海岛底部对齐水线，棕榈完整露出 | **PASS** | `z1_1600x900.png` |
| Z1→Z2 直接叠背景/顶部截断 | 三区全高全景 + 320px 淡出 + 340px 水色洗场 | **PASS** | `boundary_contact.png` |
| 按钮白框、宽度不一致、箭头坏字形 | 透明底按钮、420 宽统一、←/→ 小纸按钮、退出确认深棕字 | **PASS** | `contact_ui.png` |
| HUD 纸卡廉价 | 纸面 9-slice 在 196px 上太破，回退干净奶油卡 | **PASS（回退）** | `z1_1600x900.png` |
| Z2 AI 码头质感 | 保留滚动架构；橙色店面加冷色 tint 降低断层；最终重画 DEFERRED | **DEFERRED_TO_ARTIST** | `z2_1600x900.png` |
| 黑盒子/绿色环 | DIVE_GATE 改暖石色；食物环改海藻图 | **PASS（占位消除）** | `z3_1600x900.png`、`z2_1600x900.png` |
| 角色像贴纸 | 加龟壳/兔子水面接触阴影 | **PASS（轻量）** | `z1_1600x900.png` |
| 音效堆叠 | hitstop 与 feedback hit 加 120 ms 去重 | **PASS** | `audio_collision_after_guard.log`（无 hit_soft_02 叠加） |
| 开场菜单→分镜硬切 | 菜单 0.38 s 淡出；分镜黑缝打开 + 药水闪光 | **PASS** | `OPENING-FLOW-REPORT.md` |
| 字体太难读 | 书法体只做标题；正文/HUD 默认干净字体 | **PASS** | `menu_zh.png`、`z1_1600x900.png` |
| 1280 字号偏小 | 菜单 26–32、结算 19/18、HUD 17–21；1280 仍按 0.8 缩放 | **PASS（有保留）** | `menu_1280.png`、`z1_1280x720.png` |

## 优化前后

`screenshots/ai_art_completion/before_after_contact.png`：上排为旧版（Z1 城市/平水、Z2 旧码头/绿环、Z3 平橙天空），下排为当前版本（Z1 海岛/树、Z2 侧视码头、Z3 落日/暖水）。

---

# 第三轮复查（2026-11-21 晚）

上一张表的“水体着色器/水色洗场/按钮小纸箭头”结论已被本轮替换；以下只写本轮可验证项。

| 问题 | 处理 | 结果 | 证据 |
|---|---|---|---|
| Z2 生成背景与制作人给的 背景.png 不一致 | Z2 改用 背景.png，三份平铺，AI 日落版退役 | **PASS** | `z2_1600x900.png`、`z2_1920x1080.png`、`z2_1280x720.png` |
| 喜欢 Z3 图的水，不要程序水 | 三区改手绘图水裁片 + 透视拉伸；SubViewport/着色器不再画 | **PASS** | `z1/z2/z3_1600x900.png` |
| 区域衔接像 BUG | 平色水洗删除；白色/暖色浪幕从右往左扫，旧区左/新区右 | **PASS（有保留：浪幕存在感强）** | `boundary_z1z2.png`、`boundary_z2z3.png` |
| 文本出现兔子/乌龟 | HUD 状态卡去名，只留头像；食物/反馈行头像内联；帮助/结算/横幅去名 | **PASS** | `hud_text_clear.png`、`snack_text.png`、`pause_text.png` |
| 按钮程序边缘 | focus 方框删除；翻页箭头纯文字；图片按钮直接用图 | **PASS** | `menu_settings_text3.png`、`pause_text.png` |
| 换角色缺少反馈 | 角色外圈 0.55 s 浅金发光 + 左上头像金圈 | **PASS** | `switch_glow.png` |
| HUD 字体重影 | 去掉 2 px 偏移投影；底部文字 1 px 投影 | **PASS** | `hud_text_clear.png`、`snack_text.png` |
| 漂浮木是程序色块 | 制作人木头素材接入（01/02/03 轮换），水下剪影压暗 + 下探箭头 | **PASS** | `screenshots/art_v2/log_art2.png.png` |
| 设置页被角色压住 | 设置/退出页隐藏 rig + 史莱姆 | **PASS** | `menu_settings_text3.png` |
| 性能 | 三区 1600x900 稳态 165 FPS；1920/1280 165 FPS | **PASS** | `fps_v3.log` |
| 三档分辨率 | 9 张真实 race 截图无越界/遮挡 | **PASS** | `contact_1600x900.png`、`contact_1920x1080.png`、`contact_1280x720.png` |
| 主菜单中央“举龟” | 仍是骑龟 rig + 气球感史莱姆 | **未完成** | `menu_main_text.png` |
| Z2 长赛程重复 | 5763 px 一条循环，接缝已处理但会重复 | **有保留** | `z2_1600x900.png` |
| 近景水/泡沫 | 只有手绘平面水，无近景泡沫/焦散 | **有保留** | `z1_1600x900.png` |
| 断木堆 04 | 已裁好，未接撞击/破坏状态 | **未接** | `art_source/scene/floating_log/log_04_cut.png` |

---

# 第四轮复查（2026-11-22）

| 问题 | 处理 | 结果 | 证据 |
|---|---|---|---|
| 气泡/力气图标 | 抠白底后替换 HUD 三颗氧气/体力，满/空/欠债三态 | **PASS** | `z1_round4.png`、`tutorial-step1-1920.png` |
| 暂停/设置仍像纸片按钮 | 改纯文字 + 深色遮罩 + ▶ + 120–200 ms | **PASS** | `pause_text2.png`、`menu_settings_text4.png` |
| “小龟壳教练”口吻 | 标题改“老搭档”，台词改兄弟提醒 | **PASS** | `tutorial-step1-1920.png` |
| 开场阴影不对 | 阴影锁到码头甲板顶面；码头移到 race 层，顺序甲板→阴影→角色 | **PASS** | `intro_03.png` |
| 小木桥太简陋 | 板缝/护栏/立柱/水下桩/青苔/水影 | **PASS（程序绘制，手绘版待画师）** | `intro_03.png` |
| 区域切换白光 | 浪幕本体改水色，只有浪冠/泡沫白 | **PASS** | `boundary_10000.png`、`boundary_34000.png` |
| 水线像狗啃 | 废弃浪冠平铺；改从 波浪.png 提取上缘曲线，水纹理切片对齐，颜色不另铺 | **PASS** | `wave4_z1.png`、`wave3_z2.png`、`wave3_z3.png` |
| 主菜单中央仍是骑龟 | 用 UI参考图2 A 区“兔子举龟”卡面替换 rig | **PASS（卡面底部被原图裁切，待画师补全）** | `menu_badge3.png` |
| UI参考图2 其他可用件 | C 开场漫画/大药水、E 结算失败、B 图标、D 乌龟表情、F 场景、G 装饰 | **未接（已列优先级）** | `ROUND4-UI-OPENING.md` |
| 两个 Godot 报错 | 当前编辑器与三主场景 0 条；未复现 | **待原文** | `error_scan_round4.log` |

## 第四轮追加（2026-11-22）

| 问题 | 处理 | 结果 | 证据 |
|---|---|---|---|
| Z2 顶部缺一块 | 3× 条带按 450 px 高铺满屏幕顶（7245×450，base -150），去掉顶部羽化 | **PASS** | `z2_top_fixed.png`、`boundary_33700.png` |
| 主菜单卡面太傻 | 按制作人要求撤回，恢复原拆件 rig + 史莱姆 | **PASS（按制作人要求）** | `menu_rig_restored.png` |
| 音效是否自己合成 | 18 个 WAV 全部来自 audio.zip，未合成 | **确认** | `art_source/_incoming/audio/audio/` |

## 第六轮（2026-11-22）

| 问题 | 处理 | 结果 | 证据 |
|---|---|---|---|
| 触手程序图形 | ComfyUI 毒触手 + 毒气泡接入 HIGH_WALL | PASS（第一版） | `stone_wall1.png` |
| 河豚/巨蚌程序 | 保留为临时素材 | 临时 | `stone_rock2.png`、`clam_z3b.png` |
| 角色动画不足 | rig 增加待机/跑动/游泳/下潜/受击 | PASS（rig 级） | `rig_anim_z1.png` |
| 切换不明显 | 金框/亮底/回弹 + 星点，删除黄圈 | PASS | `hud_active.png`、`switch_a/b.gif` |
| 下潜仍有阴影 | 按深度淡出，水下不画椭圆 | 实现完成，截图待补 | code |
| 水面静态 | 连续条带 + 漂移/呼吸；Shader DEFERRED | 部分 | `r7_z1/z2/z3_1600x900.png` |
| 空格 UI | ComfyUI 空格键接入 | PASS | `tutorial-step*.png` |
| K 提示 | 移到对话框右侧，可点 | PASS | `tutorial-step1-1920.png` |
