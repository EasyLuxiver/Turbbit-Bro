# 角色初始姿势 / 序列帧第一帧参考

日期：2026-11-22
来源：用游戏真实拆件 rig（`scenes/cutout_rig.tscn` + `art_source/pose/pose.json`）渲染，不是重画的新角色。

## 文件

| 文件 | 用途 |
|---|---|
| `art_source/character_ref/character_initial_pose.png` | **透明底 2048×2048**，正式第一帧参考 |
| `art_source/character_ref/character_initial_pose_white.png` | 白底 2048×2048，快速查看 |
| `art_source/character_ref/character_initial_pose_guide.png` | 网格 + 接地线 + 轴心 + 标注，给画师对位 |
| `screenshots/ai_art_completion/character_initial_pose*.png` | 同上，截图目录副本 |

## 对位信息

- 画布：2048×2048，透明底。
- 游戏默认朝向：乌龟朝右，兔子正面偏 3/4。
- 轮廓：1230×1289 px（x 409..1639，y 379..1668）。
- 建议轴心：接地线中心 **(1024, 1668)**。
- 接地线：y=1668（乌龟鳍底）。
- 阴影：单独一层，不烘进角色；水面用涟漪，码头用暖棕接触影。

## 序列帧规格

- 播放 12 fps；需要更顺时按 24 fps 导出、每张停 2 帧（on twos）。
- 乌龟：岸上待机 4 / 蓄力 2 / 跃入 4 / 入水 4 / 水面待机 4。
- 兔子：桥面待机 4 / 预备 2 / 跳跃 5 / 落壳 3 / 壳上待机 4。
- 特效：水花 6、涟漪 4。
- 每帧保持同一画布、同一轴心、同一朝向；不要缩放角色来适配画布。

## 重新渲染

`scripts/test/render_character_pose.gd` + `scenes/render_character_pose.tscn`。运行：

```
Godot_v4.7-stable_win64_console.exe --path . --resolution 1600x900 res://scenes/render_character_pose.tscn
```

会覆盖 `character_initial_pose.png`。拆件源文件在 `art_source/rabbit/`、`art_source/turtle/`，姿势在 `art_source/pose/pose.json`。
