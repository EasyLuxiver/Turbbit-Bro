# TURBBIT 角色动画 Stage A：素材盘点、备份与异常报告

日期：2026-11-21  
模式：CONTROLLED_WRITE  
范围：`art_source/sheets`、`rabbit`、`turtle`、`pose_board`

## 1. 目标

完整盘点现有兔子/乌龟拆件与新增背景、波浪、礁石；备份原始素材；给出异常与画质报告，判断这批素材能否支撑后续待机、移动、跳跃样片。

## 2. 已完成

- 盘点 `art_source` 下 68 张图片，逐张记录：路径、尺寸、模式、字节数、SHA-256、alpha bbox、内容 bbox、覆盖率、Laplacian 锐度、semi-alpha/白边像素、主色。
- 备份 `sheets / rabbit / turtle / pose_board` 共 **79 个文件**到 `_backup/2026-11-21_stageA/`；逐文件 SHA-256 与源文件 **79/79 一致**。
- 生成源素材 contact sheet、背景/波浪/礁石 contact sheet、派生 2×/4× contact sheet。
- 生成关节/接缝/脚环/龟颈、前鳍根部、波浪白边、礁石 bbox、背景条带、1×/2×/4× 对比等异常样张。
- 在真实窗口打开 `source_contact.png`、`upscale_compare_4408.png`、`issue_right_arm.png` 进行肉眼检查。

## 3. 新增文件

```
art_source/_stageA/
  inventory.json
  INVENTORY.md
  ANOMALIES.md
  evidence/
    source_contact.png
    background_contact.png
    derived_contact.png
    upscale_compare_4408.png
    wave_fringe.png
    reef_bbox.png
    background_strip.png
    issue_right_arm.png
    issue_left_arm.png
    issue_front_fin.png
    issue_rear_cuff.png
    issue_turtle_neck.png
    source_front_fin.png
    source_rear_fin.png
art_source/_backup/2026-11-21_stageA/
  sheets/ rabbit/ turtle/ pose_board/
  BACKUP-SHA256.txt
  BACKUP-SHA256.json
```

原始素材未修改。

## 4. 使用工具

- Python 3.14 + Pillow + OpenCV 5.0 + NumPy：盘点、哈希、锐度、alpha 边缘统计、contact sheet。
- Windows 默认图片查看器：真实窗口肉眼检查。
- 本阶段未下载/安装新工具；Upscayl / IOPaint 未使用。

## 5. 原图与修复后对比

本阶段只做盘点，不做最终修复。已生成一组 **1× / 2× / 4×** 对比：

- `evidence/upscale_compare_4408.png`
- 结论：现有 2×（hires2）与 4×（hires_anime）**锐度反而下降**（4408：1235 → 559 → 98），4× 更平滑、白边感更强，不能作为默认高清素材。

## 6. 异常摘要

1. 角色拆件 396×378，内容只有 47–156px；兔脸 57×41，锐度 262（最低）。
2. 波浪件 alpha 边缘污染重：`波浪.png` semi-alpha 13,131 / 白边 1,649；`波浪2.png` 1,231 / 376；顶部白色浪冠明显。
3. 右臂肘部双描边、左前臂切口线、前鳍根部空洞、后鳍自带绿色脚环、龟颈深绿补缝块——关节/接缝问题，锐化不能解决。
4. 背景 `背景.png` 仅 1921×358 港口条带，不是 1920×1080 完整背景；只有 Z2 风格。
5. 礁石 `礁岩.png` 1921×712，实际内容只有 241×294 一块，偏右且不可平铺。
6. 派生 4× 件平滑/白边，眼睛/嘴 792 件因 pivot 仍按 396 坐标，之前测试飘出头外。

详见 `ANOMALIES.md` 与 `evidence/`。

## 7. 每个动作的测试结果

本阶段不做动作，无动作测试。Stage A 仅判断素材能力：

| 动作 | 素材是否够 |
|---|---|
| 待机 / 游泳浮 / 滑行 | 够做样片；兔子手臂整体跟随，不局部摆 |
| 整组跳 + 壳 squash | 够做样片；手臂/腿锁死 |
| 摆臂跳 / 收腿跳 | 不够；需先合并肢体/重画接缝 |
| 挥拳/拍打 | 仅单块合并手臂可行 |
| 踢腿 | 仅靴+小腿小摆；没有大腿 |
| 缩头/探出 | 仅小范围 |
| 受击/倒地 | 够做 |
| 换脸/眨眼/喊话 | 够做 |
| 跑动循环 | 不够；没有大腿 |
| 三区完整背景 | 不够；只有 Z2 条带 |

## 8. 穿帮动作及弃用原因

本阶段尚未制作动作，无弃用动作。已确认的禁止项：

- 不允许用现有两段手臂直接做大幅摆臂/挥拳。
- 不允许用“靴+小腿”直接做跑动/收腿跳。
- 不允许把前鳍按当前 pivot 大幅旋转；会脱壳。
- 不允许用现有 4× 派生件当高清源。

## 9. 场景接入结果

本阶段未接入游戏。场景素材可用性：

- 背景条带只能先做局部 Z2 接入试验；缺 Z1/Z3，不能假装三区完成。
- 波浪需先 Alpha 去白边/平铺；礁石需裁成独立件。
- 未改 Godot 场景、未导出、未部署。

## 10. BUG 修复清单

本阶段只做只读盘点，不修 BUG。未修改游戏逻辑、碰撞、输入、计分、氧气、体力、best.json。

## 11. 实际运行 FPS / 性能

本阶段无游戏运行，无 FPS 数据。未接入动画，性能影响为 0。

## 12. 未解决问题 / 风险

- 清晰度路线未定：矢量描线 vs 2× Upscayl vs 手工 Krita；Stage B 先做小样对比。
- 手臂/腿的关节没有共用 pivot；不合并/重画就不能做摆臂、收腿、挥拳、踢腿。
- 前鳍 root pivot 未重锚；当前只能冻结。
- 背景/波浪/礁石数量与分辨率不足；需要补件或裁切/平铺。
- 现有 2×/4× 派生件不可直接使用。

## 13. 下一阶段建议

1. Stage B：选 **右前臂 + 龟头**，做 1× / 2× / 矢量 / 手工修复四种对比；只做小样，不批量。
2. 决定兔子手臂是“合并单层”还是“保留两段 + 手工肘线”；决定腿是否补大腿件。
3. 乌龟前鳍先重锚根 pivot，再决定摆动幅度。
4. 场景素材先做波浪 Alpha 清理与礁石裁切，背景只做 Z2 局部接入。

## 14. 验收

- 真实窗口已打开原图/异常样张；本阶段无玩法，不做有趣性结论；只判断素材能力。
- **素材足够做待机、游泳/滑行、整组跳样片；不足做摆臂跳、跑动、完整三区背景。**
