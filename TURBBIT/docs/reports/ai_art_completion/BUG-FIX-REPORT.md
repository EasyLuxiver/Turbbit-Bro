# 表现层 BUG 修复报告

## 第一轮

- `StyleBoxTexture` 上访问 `bg_color` 报错：tutorial 按类型分支。
- 按钮白框：flood-fill 去底生成 transparent 贴图。
- 按钮宽度/箭头/退出确认对比度。
- Z1→Z2 直接叠背景、Z2 顶部截断：全景 + 320px 淡出 + 340px 洗场。
- HUD 数字难读：书法体只做标题，正文默认。
- best.json 探针假纪录：还原 296.63 / -1 / 54。

## 第二轮

| BUG | 原因 | 修改 | 证据 |
|---|---|---|---|
| 最上面水线静态 | 浪冠只跟 cam_x，水体顶边是直色带 | water_flow.gdshader 水线噪声动画；浪冠加时间漂移/bob | clean_z1.png；GIF |
| 水下线条像程序生成 | 正弦焦散/规则色带 | 删正弦；着色器噪声位移的 3 条流动线 | clean_z1/z3.png |
| 水面太脏 | 密集 fbm 斑驳/大块焦散 | 干净三段实色 + 极淡线 | clean_z1.png |
| Z1 树太低被挡 | 全景按海平面对齐，岛底沉到水线以下 | base_y -170 → -290，岛底对齐水线 | z1_1600x900.png |
| 碰撞音效叠两层 | hitstop + feedback hit 同时播 | `_last_hit_ms` 120ms 去重 | audio_collision_after_guard.log |
| 菜单→分镜硬切 | 场景直接切换 | 菜单 0.38s 淡出 + 分镜黑缝打开 | OPENING-FLOW-REPORT.md |
| 分镜→教学生硬 | 分镜淡出后直接换场 | 教学 0.38s 从黑淡入 | tutorial.png |
| 暂停/恢复无音效状态 | AudioManager 暂停时全静音 | 暂停 stop_all；允许 ui_*；恢复不续播 | pause_zh.png；日志 |
| 字体授权未决 | name 表无 license | 制作人确认 Apache 2.0；保存 LICENSE/NOTICE | assets/fonts/ |

## 编辑器解析错误

`stage21_shark_pack.gd` 找不到 `res://scripts/systems/level_data.gd`：文件存在；headless 正常。多为项目根开成 `D:\GAMESTUDIO` 或缓存未重载；用 TURBBIT project.godot 打开并 Reload Project。未改测试判据。

## 第三轮（2026-11-21 晚）

详见 `BUGFIX-ROUND3.md`。摘要：

- 删除音频 zip 里的 macOS `__MACOSX/._*.wav`，消除几十条 “Not a WAV file”/“Can't save empty resource” 导入报错。
- `cutout_rig.gd` 在 `add_child` 前关掉 Bone2D 自动计算，消除每个 rig 19 条 `No Bone2D children` WARNING。
- `hud.gd _set_keycap` 按 `StyleBoxTexture/StyleBoxFlat` 分支，修掉键帽触发的类型赋值 SCRIPT ERROR。
- 设置/退出页隐藏中央 rig + 史莱姆；HUD 纸卡去掉 2 px 重影投影。
- 旧回归脚本的 `_panels["br"]`、失败场景 `race.turtle` 等空引用加保护；未改断言预期。
