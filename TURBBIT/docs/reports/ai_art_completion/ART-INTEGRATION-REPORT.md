# 资产接入报告

## 第一轮（背景/UI/字体/基础音频）

- race.gd：`_v2_panorama` 三区 4096×1024 全景；8%/5%/4.8% 视差；不再屏幕锁定/短条带。
- 区域交界：320px 淡出 + 340px 水色洗场。
- UI：透明底按钮、420 宽统一、←/→ 小纸按钮、深棕退出确认、纸面板、标题书法体。
- 障碍：DIVE_GATE 暖石；食物环海藻。
- 字体：犬仓丘丸子集（标题）；LICENSE/NOTICE 已保存。
- 音频：AudioManager autoload，10 池，18 流。

## 第二轮（本轮新增）

- **水体着色器**：新增 `shaders/water_flow.gdshader`；`race.gd` 里 `_water_vp`（1600×900 SubViewport）+ `_water_rect`（ColorRect）渲染。
  - 干净三段实色 + 噪声位移的 3 条流动水线；水线边缘用噪声+正弦动画；Z3 暖色 uniform。
  - `_v2_water` 改为：设置 uniform → 画 SubViewport 纹理 → 画浪冠（加时间漂移 + 上下 bob）。
  - 删除原程序色带/正弦焦散/光柱/粒子。
- **Z1 树被挡**：Z1 全景 base_y -170 → -290，让海岛底部对齐水线，棕榈完整露出。
- **Z2 断层**：Z2 全景加 `Color(0.86,0.88,0.90)` tint，降低橙色饱和度；最终重画 deferred。
- **角色接触**：`_draw_contact_shadows` 给龟壳/兔子加水面接触阴影；不改物理位置。
- **音效事件扩展**：turtle_leap、turtle_dive/surface（diving 变化）、catch、oxygen_low、shark_bite、pause/resume ui_confirm、场景切换 stop_all；hit 120ms 去重。
- **开场过渡**：
  - 菜单开始按钮 0.38s 淡出 → 分镜；
  - 分镜黑缝打开 + 0.9s 紫色药水闪光；
  - 分镜加 turtle_leap/splash/rabbit_jump/rabbit_land；
  - 教学 0.38s 从黑淡入（仅 intro_played）；
  - `--capture-flow`/`--capture-intro` 取证模式。
- **字体授权**：Apache 2.0 确认；`assets/fonts/LICENSE-Apache-2.0.txt` + `NOTICE-GuruQiuWan.txt`。

## 未改

玩法、关卡、碰撞、数值、输入、角色能力、best.json、石头障碍数据。未导出/构建/部署/提交 Git。

## 第三轮（2026-11-21 晚，覆盖第二轮的水体/过场说法）

第二轮写的“水体着色器 + 320px 淡出 + 水色洗场”**已被本轮替换**，不要再按旧报告验收。

- Z2：改用制作人 `art_source/sheets/背景.png`。三份平铺为 `z2_dock_3x.png`（5763×358），视差 0.17；顶部 42 px 羽化融进淡彩天空。AI `z2_pano.png` 退役。
- 水体：`z*_water.png` 从对应全景的干净中段裁出，透视纵拉；`_v2_water` 只画三张手绘图水 + 慢漂/呼吸，不再创建 SubViewport/ShaderMaterial。
- 区域交界：删除 `_v2_zone_wash` 平色水洗；`_v2_wipe_state` 给出浪幕 x 与 incoming 区域，`_v2_draw_tex_clipped` 让旧区只画浪幕左边、新区只画右边；`_v2_wipe_foam` 画上窄下宽的白色/暖色浪幕和浪沫。交界判定按玩家 x（镜头 -300）。
- 漂浮木：制作人 2026-11-21 `漂浮木障碍物.zip` → `art_source/scene/floating_log/log_01..03_cut.png`；FLOATING_LOG 的 above-water 段用木头贴图，水下段用同一贴图压暗 + 冷色水线光和两个下探箭头。
- UI 文案：HUD 状态卡去掉“兔子/乌龟”名字，只留圆头像 + 操控金圈；食物行/反馈行把角色名换头像；暂停帮助、结算提示、事故横幅、失败台词去掉角色名和长句；`_render_role_row` 吞掉头像后的冒号。
- 按钮：`UiTheme.style_button` 的 focus 改 `StyleBoxEmpty`，不再画程序金框；暂停翻页箭头改 flat 纯文字。
- 换人：`_draw_switch_glow` 0.55 s 浅金发光；`bro_portrait.controlled` 给左上头像金圈。
- HUD 字体：`hud.gd _label` 默认去掉 2 px 偏移黑投影（重影来源）；底部水面文字用 1 px 投影。
- 修复：设置/退出确认页隐藏中央 rig + 史莱姆；`--capture-settings` 走 `_refresh()`。

证据：`screenshots/ai_art_completion/ROUND3-Z2-WATER-UI.md` 里列的截图、`fps_v3.log`、`contact_*.png`。
