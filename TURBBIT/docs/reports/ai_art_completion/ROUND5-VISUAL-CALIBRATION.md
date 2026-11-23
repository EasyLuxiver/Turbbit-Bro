# 第五轮：视觉比例校准、连续水面、角色锚点、动物障碍

日期：2026-11-22
模式：CONTROLLED_WRITE。未改玩法答案/触发顺序/难度曲线；未导出/构建/部署/Git。

## 1. 比例与碰撞校准

完整表：`VISUAL_COLLISION_CALIBRATION.md`。

关键真值：

- 视口 1600×900；相机 `(turtle.x+300, 300)`；屏幕 y = content y + 150。
- 视觉水线 300；玩法壳心 334；世界 y 偏移 +34；反下潜 368–418（+34 后 402–452）。
- 本轮**没有改碰撞 rect 或潜水深度**。角色/障碍视觉按现有判定对齐；如果实际游玩仍出现“看到过了却撞”，需要单独批准改某个障碍的判定。
- Z2 背景保留制作人原图（7245×450 全高），未重画；整排建筑倒影已删除。

## 2. 连续水面

- 生成 `z1/z2/z3_waterline.png`：从对应水纹理顶部 80 px + 波浪 alpha + 白色泡沫边；单条 4096 级连续条带，浪谷在 300、浪峰约 276。
- 不再使用低分辨率采样曲线、6 px 竖切片、平铺浪冠图；颜色直接来自水纹理，不另铺色带。
- 去掉上一版多条白线：只保留一条近景浪冠；水纹理自身涟漪作为远景细节。
- 证据：`screenshots/ai_art_completion/r6_z1/z2/z3_1600x900.png`、`r6_*_1920x1080.png`、`r6_*_1280x720.png`。
- Z2 水面换成更浅的运河色，避免深蓝横带。

## 3. 角色锚点、阴影、灰尘

- `cutout_rig.contact_point("rabbit"/"turtle")`：按当前姿势精灵的实际最低点返回脚底/壳底。
- 开场阴影用接触点；码头上暖棕影，入水后改水线涟漪，不再留水面椭圆。
- 开场灰尘从真实接触点生成，不再用 `rabbit_x-8`/`DECK-18` 固定坐标。
- 证据：`screenshots/ai_art_completion/intro_03.png`；`tutorial-step1-1920.png`。

## 4. 教学 UI / K 跳过 / 字体 / 三格提示

- 标题“老搭档”改为 **“龟壳”**。
- K 跳过从底部移到龟壳对话框右侧，小键帽 + 跳过，可点；键盘 K 仍有效。
- 乌龟台词用标题字，字号 20；提示保持默认字体保证可读。
- 第三拍提示（tutorial step3）改红色 + 0.18 s 提示面板震动 + 警告音；前两拍中性。
- 帮助页翻页箭头改为主菜单同款小三角 `◀ / ▶`，金色、字号 18。
- 证据：`docs/reports/longrun/feel13/tutorial-step1-1920.png`、`tutorial-step3-1920.png`、`screenshots/ai_art_completion/pause_tri.png`。

## 5. 角色切换反馈

- 删除常驻黄色整圈 `_draw_control_ring()`。
- 换人瞬间在角色周围画 10 个金色四角小星，向外散开 0.55 s；不形成圆环。
- 左上 HUD 当前头像柔光 + 右上小三角 + 轻微提亮；不写角色名。
- 证据：`screenshots/art_v2/switch_sparkle2.png`。

## 6. 动物障碍（第一阶段）

- `HIGH_WALL` → **巨型章鱼触手**：粗触手柱 + 螺旋卷尖 + 侧臂，程序摆动；原墙楣/墙身判定和 102..236 跳跃窗口不变。
- `SURFACE_ROCK` → **河豚**：鼓气、刺、眼睛/嘴/鳍，坐水线；判定不变。
- `DIVE_GATE` 默认 → **巨蚌贝壳**：扇贝肋 + 铰合点 + 壳底暗边，玩家从壳底下方潜过；Z2 `sluice_gate` 保留船闸。
- 证据：`screenshots/art_v2/stone_wall1.png`、`stone_rock2.png`、`clam_z3b.png`。
- 未接：螃蟹钳、鲸尾、鳄鱼、鳗鱼嘴；已在 `OBSTACLE-REPLACEMENT-LIST.md` 列出尺寸/优先级。

## 7. 浮木提示 / 区域过场 / Z2 反光

- 删除浮木前的青色 `dive_here`、方向箭头、重复水下小箭头；保留木头轮廓、水下剪影和水线泡沫。
- 区域过场浪幕本体用水色（Z2 青绿 / Z3 暖橙），只有浪冠/泡沫为白；不再像白光闪过。
- Z2 整排建筑 96 px 镜像倒影删除，只保留水面本身。
- 证据：`screenshots/art_v2/boundary_10000.png`、`boundary_34000.png`、`r6_z2_1600x900.png`。

## 8. 结算页 / 音效

- 结算页压缩到约 820×630；明细进 200 px 滚动区，**“再玩一次/返回主菜单”固定在底部**，1600/1280 都可见。
- 证据：`screenshots/art_v2/result_compact2.png`、`result_compact2_1280.png`；`stage65_result_score` PASS。
- 音效整体再降 4 dB（UI 音不降）；潜水/上浮单独从 -4 降到 -10 dB。

## 9. 验证

- 编辑器导入/解析：0 条 ERROR/WARNING（`/tmp/editor_r6.log`）。
- 主菜单 / race / tutorial：0 SCRIPT ERROR。
- 三区 1600×900 稳态：165 / 165 / 165 FPS（`fps_round6.log`）。
- `menu_v2_probe` 15/15、`stage13_tutorial_flow` 9/9、`stage56`、`stage65`、`stage4_hud_layout` PASS。
- 既有旧文案断言仍 FAIL（`stage7_food_readability` 等），未改测试判据。

## 10. Godot 报错

本轮扫描**未出现 Godot 报错**：编辑器 0 条，主菜单/race/tutorial 0 条 SCRIPT ERROR。若制作人那边仍有两个报错，请贴原文；当前没有可逐字引用的两条报错。

## 11. 未完成 / 有保留

- 对话框、HUD 小卡、失控条还没有用 ComfyUI/画师手绘底材替换，仍是纸面 9-slice；这是下一项。
- 螃蟹钳、鲸尾、鳄鱼、鳗鱼嘴未接；章鱼/河豚/巨蚌是程序绘制第一阶段，等画师纹理/关键帧。
- 角色手绘序列帧未产出；第一帧参考已交，rig 动作继续用。
- 碰撞 rect/潜水深度未改；若仍“看过了却撞”，需要批准单点改判定。
- 切换反馈只有静态截图，未生成 GIF。
- 水面只保留近景一条浪冠 + 水纹理涟漪；若必须三层独立条带，需要画师补远景/近景水层。
- Z2 长赛段重复感仍在，模块化计划未执行。
