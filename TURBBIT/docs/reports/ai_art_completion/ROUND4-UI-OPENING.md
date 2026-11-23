# 第四轮：HUD 图标、暂停/设置、开场阴影与小桥、过场与水线

日期：2026-11-22
范围：表现层（hud.gd / status_icons.gd / menu.gd / pause_menu.gd / locale.gd / race.gd / intro_scene.gd / intro_overlay.gd / opening.gd）与派生 UI 图标。
未改玩法、关卡、碰撞、数值、输入、best.json；未导出/构建/部署/Git。

## 1. 气泡 / 力气图标

- `sheets/气泡.png` = 氧气 3 颗；`sheets/力气.png` = 体力 3 颗。
- 两张原图是不透明白底，已按边界 flood-fill 抠白，输出：
  - `art_source/ui/generated/icon_bubble.png`（44×43）
  - `art_source/ui/generated/icon_fist.png`（55×58）
- `status_icons.gd` 不再程序画圆/拳头：满 = 原色，空 = 18% 不透明，欠债压冷灰。
- 证据：`screenshots/ai_art_completion/z1_round4.png`、`tutorial-step1-1920.png`。

## 2. 暂停 / 设置改成主菜单风格

- 暂停：去掉纸面板和 9-slice 图片按钮；深色遮罩 + “已暂停”标题字 + 三行纯文字（继续游戏 / 重新开始 / 返回主菜单），选中 ▶ + 金色 + 1.06 缩放，120–200 ms。帮助正文保留在下方，翻页箭头纯文字。
- 设置：去掉 PanelContainer / 图片按钮；标题 + 三行纯文字（语言 / 全屏 / 返回），底部按键提示。
- 退出确认也改成深色遮罩 + 两张文字选项（取消 / 退出）。
- 证据：`screenshots/ai_art_completion/pause_text2.png`、`menu_settings_text4.png`。
- `menu_v2_probe` 窗口化 15/15 PASS；`stage56_pause_help` PASS。

## 3. “小龟壳教练”与乌龟台词

- `tutorial.title` 从“小龟壳教练 / COACH SHELL”改为“老搭档 / OLD BRO”；标题字号从 18 提到 22，用标题字。
- 台词改成兄弟提醒，不再教学口吻：
  - “喂，别东张西望，看前面。”
  - “我自己会往前游。你看着点潜和跃，别磕我的壳。”
  - “行，现在两边都听你的了。”
  - “前面你来，我盯着。”
- 暂停帮助页也改成自然说话（“我这边自己往前游，你管 ↑ 跃、↓ 潜；换到他那边，↑ 跳、↓ 趴低”），不再写“我先潜，你跳”这种口令。
- 证据：`docs/reports/longrun/feel13/tutorial-step1-1920.png`。

## 4. 开场阴影与小木桥

- 开场不是用正式 cutout rig 的旧 `opening.gd`，而是 `intro.tscn`：race 场景 + intro_overlay。之前角色的接触阴影画在水面 `surface_ref()`，但角色站在 70 px 高的码头上，所以影子落到水里——这就是“阴影不对”。
- 修复：
  - `intro_scene` 给 race 写 `intro_actor_ground=DECK`；`race._draw_contact_shadows` 在码头上时把影子锁到甲板顶面，跳起时按高度缩小/变淡；码头上的影子用暖棕，水里才用冷蓝。
  - 码头从 overlay 移到 race 的绘制层，保证顺序是“甲板 → 角色阴影 → 角色”；overlay 只留黑缝/水花/淡出。
  - 码头重画：长甲板 + 4 px 亮顶 + 8 px 暗底、26 px 板缝、护栏与立柱、每 110 px 一根桩（水上暖木、水下压暗、水线青苔、水下倒影），桥面下水影只做窄带，不再用巨大椭圆盖到天空。
- 证据：`screenshots/ai_art_completion/intro_03.png`（新甲板/阴影）。
- 动画规格（给画师）：12 fps 播放，24 fps 导出 on twos；乌龟 岸上待机 4 / 蓄力 2 / 跃入 4 / 入水 4 / 水面待机 4；兔子 桥面待机 4 / 预备 2 / 跳跃 5 / 落壳 3 / 壳上待机 4；水花 6、涟漪 4。阴影单独一层，轴心在脚底/壳底。
- 小桥尺寸：游戏内 260–320 px 宽；2× 交付 640×256：桥面 560×24（y=72..96）、4 根桩 20×120（x=80/220/360/500，y=96..216）、水线 y=176、桥下阴影 560×64、轴心 (320,216)。PSD 分甲板/桩/青苔/阴影层。

## 5. 主菜单中央改用 UI参考图2 A 区

- `sheets/UI参考图2.png` A 区的“兔子举龟”卡面裁成 `art_source/ui/generated/menu_badge.png`（126×164，圆角遮罩）。
- 主菜单中央用它替换拆件 rig（rig 保留为回退），加软阴影、慢浮；史莱姆缩小到卡面左下。
- 证据：`screenshots/ai_art_completion/menu_badge3.png`。
- 其余可用但本轮未接：C 区三格漫画 + 大药水泼溅（开场）、E 区结算/失败纸板、B 区图标按钮、D 区乌龟表情/对话气泡、F 区海边小镇、G 区装饰件。

## 6. 区域过场：不再是白光

- 之前是全高白色浪幕，观感像白光闪过。
- 现在浪幕本体用水色：Z1→Z2 青绿 `(0.16,0.52,0.60)`，Z2→Z3 暖橙 `(0.92,0.46,0.28)`；只有浪冠/浪沫是白的，水线处加白浪和一条浪冠线。
- 证据：`screenshots/art_v2/boundary_10000.png`、`boundary_34000.png`。

## 7. 背景与水面的线：用波浪曲线的连续水线

第一版把 `wave1_crest.png` 平铺在水线上，结果是小三角锯齿（“狗啃”），已废弃。

现在：
- 启动时从 `sheets/波浪.png` 的 alpha 上缘提取一条 **0..1 的水线曲线**（`_wave_profile`），用两个不同周期混合，得到连续平滑的起伏，不平铺浪冠图。
- 水面纹理按 6 px 竖切片绘制，每片顶边跟着曲线上下；颜色完全来自水纹理本身，不再额外铺色带，所以不会“一块一块”。
- 水线只画一条 5 px 软泡沫 + 2 px 白线，不再画锯齿块。
- 证据：`screenshots/art_v2/wave4_z1.png`、`wave3_z2.png`、`wave3_z3.png`。

## 8. 验证

- 编辑器导入/解析：`error_scan_round4.log` 0 条 ERROR/WARNING。
- 主菜单 / race / tutorial headless 各 120 帧：0 SCRIPT ERROR。
- 三区 1600×900 稳态：165 / 165 / 165 FPS（`fps_round4.log`）。
- `menu_v2_probe` 15/15、`stage13_tutorial_flow` 9/9、`stage56` PASS、`stage4_hud_layout` PASS。

## 9. 仍未完成 / 有保留

- 你提到的“两个 Godot 报错”我没能复现；当前编辑器/三主场景都是 0。需要你贴两条原文或告诉场景，我再定位。
- UI参考图2 的 C/E/B/D/F/G 还没接；本轮只用了 A 区卡面和气泡/力气。
- 开场角色动画仍是现有 cutout rig 的程序动作；手绘张数规格已给，等画师出帧。
- 旧测试仍有一批 **FAIL 断言**（不是报错）：它们还在断言旧菜单按钮文字、旧 HUD 名字、旧 snack 文案。未改断言。

## 10. 追加修正（制作人 2026-11-22）

- **Z2 顶部缺块**：原来码头条带只到 -58，屏幕上方 -150..-58 露出游戏天空，读作缺了一块。现在把 3× 条带按 450 px 高显示（7245×450，base -150），条带自己的天空填满屏幕顶部，不再露出平色天空带；同时去掉顶部 42 px 羽化，避免顶部再出现一条淡边。证据：`screenshots/art_v2/z2_top_fixed.png`、`boundary_33700.png`。
- **主菜单卡面撤回**：制作人认为 UI参考图2 A 区卡面“太傻”，已恢复原拆件 rig + 史莱姆（`menu.gd` 不再创建 `_badge`，`_rig.visible=show_scene`，史莱姆回 (800,380)/1.0）。`menu_badge.png` 保留未用。证据：`screenshots/ai_art_completion/menu_rig_restored.png`。
- **音效来源**：18 个 WAV 全部来自制作人 `audio.zip`（`art_source/_incoming/audio/audio`），本轮未合成任何波形；只做导入、播放池、音量和事件绑定。
