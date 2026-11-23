# 第三轮报错修复（2026-11-21 晚）

范围：只修报错/控制台噪音与因本轮 UI 改动产生的空引用；未改玩法、关卡、碰撞、数值、输入、best.json。

## 修掉的报错

### 1. 导入时几十条 “Not a WAV file / Can't save empty resource”
- 现象：打开项目或重新导入时，`._*.wav` 刷屏：
  `ERROR: Not a WAV file. File should start with 'RIFF'...`
  `ERROR: Can't save empty resource to path 'res://.godot/imported/._*.sample'`
- 根因：音频 zip 里带 macOS 的 `__MACOSX/._*.wav` 资源叉文件（每个 212/368 字节），Godot 把它们当 WAV 导入。
- 处理：删除 `art_source/_incoming/audio/__MACOSX/` 和 `.godot/imported/._*.md5` 残留；真实 `assets/audio/*.wav` 未动。
- 验证：`screenshots/ai_art_completion/error_scan_before.log` → `error_scan_after.log`，后者 0 条 ERROR/WARNING。

### 2. 每个角色 rig 刷 19 条 Bone2D WARNING
- 现象：主菜单/比赛/教学/失败页每次加载都刷：
  `WARNING: No Bone2D children of node t_shell. Cannot calculate bone length or angle reliably.`
- 根因：`cutout_rig.gd` 在 `skeleton.add_child(bone)` 之后才设
  `bone.auto_calculate_length_and_angle = false`；Skeleton2D 挂载时已经调用了
  `calculate_length_and_rotation`。
- 处理：把 `auto_calculate_length_and_angle = false` 移到 `Bone2D.new()` 之后、
  `add_child` 之前（`scripts/characters/cutout_rig.gd:_build_one`）。
- 验证：`menu_clean_after_bone_fix.log` 中 `No Bone2D children` 计数为 0。

### 3. HUD 键帽运行时报错
- 现象：救援/提示触发的瞬间：
  `SCRIPT ERROR: Trying to assign value of type 'StyleBoxTexture' to a variable of type 'StyleBoxFlat'.`
  at `hud.gd:_set_keycap`
- 根因：键帽已改成纸面 `StyleBoxTexture`，`_set_keycap` 仍声明 `StyleBoxFlat` 并写
  `bg_color/border_color`。
- 处理：按实际类型分支——`StyleBoxTexture` 用 `modulate_color` 提亮，`StyleBoxFlat`
  才写 `bg_color/border_color`。
- 验证：`hud_keycap_error_before.log` 有该错误 → `hud_keycap_error_after.log` 0 条。

### 4. 设置页角色 rig 压住文字（视觉 BUG）
- 现象：打开“调整状态/设置”时，中央兔子举龟 rig 和史莱姆画在纸面板上方，遮住标题和按钮。
- 根因：`menu.gd` 的 `_refresh()` 没有同步 `_rig/_slime.visible`；`--capture-settings`
  又直接走 `_build_ui()`，绕过了可见性同步。
- 处理：`_refresh()` 统一按 `_settings_open/_quit_confirm_open` 隐藏场景；
  `_ready()` 的设置路径改走 `_refresh()`。
- 验证：`menu_settings_text3.png`。

### 5. HUD 小字重影
- 现象：状态卡上的“失控/氧气/体力/区域/赛程”像有双影。
- 根因：`hud.gd _label()` 给所有 HUD 文字加了 2 px 偏移黑影，小字号读成重影。
- 处理：纸卡内文字默认不加投影；只有直接压在水面的底部文字保留 1 px 投影。
- 验证：`hud_text_clear.png`、`snack_text.png`。

### 6. 测试脚本因旧 HUD/菜单 API 产生的空引用（不是游戏运行错误）
这些错误只在跑旧回归场景时出现；已加最小空值保护，避免错误刷屏，但**没有改断言去让测试通过**：

- `stage4_hud_score.gd` / `stage4_hud_layout.gd` / `stage7_drift_visible.gd`：
  `_panels["br"]` 已被 FEEL-24 移除 → 访问前 `has()` 判断。
- `stage3_playtest.gd`：失败/换场后 `race` 被释放或换成 `fail.gd`，仍访问
  `race.turtle/hazard_groups/passed_count` → 新增 `_race_ok()` 守卫，并在 await 后复查。
- `stage4_menu_input.gd`：旧菜单按钮文字找不到时不再对 null 取 rect；结果页不再强写
  `test_disable_hazards`。
- `stage4_bilingual.gd`：HUD 名字标签已按制作人要求删除 → 取不到时只记失败，不崩。
- `stage4_lesson_prompt.gd`：race 被释放后停止读 `turtle`。
- `stage4_opening_pause.gd`：开场时长常量从 `OPENING_TIME` 改为 `TOTAL` → 读取时兼容两者。

## 仍然失败、但不是报错的检查

以下是**断言过期**，不是脚本错误；没有改测试预期：

- `stage4_bilingual`：仍断言菜单旧按钮“开始追逐/设置/退出游戏”和旧事故横幅文字。
- `stage4_hud_score` / `stage7_food_readability`：仍断言 snack 文本含 `TURBO/BITT/TUBO/兔子`；新 HUD 用头像代替。
- `stage4_menu_input`：仍按旧菜单按钮文字找控件。
- `stage3_playtest`：自动驾驶在第一圈 rock2 和 Z3 仍会吃事故，最终进失败页而不是结算页；这是测试/驾驶器与当前玩法节奏的旧问题，不是渲染报错。本轮只把后续的 `previously freed` 空引用挡掉。

## 证据

- `screenshots/ai_art_completion/error_scan_before.log` / `error_scan_after.log`
- `screenshots/ai_art_completion/hud_keycap_error_before.log` / `_after.log`
- `screenshots/ai_art_completion/menu_clean_after_bone_fix.log`
- `screenshots/ai_art_completion/race_clean_20s.log`
- `screenshots/ai_art_completion/menu_settings_text3.png`、`hud_text_clear.png`

未导出/构建/部署/Git；`best.json` 仍为 `296.63 / -1 / 54`。
