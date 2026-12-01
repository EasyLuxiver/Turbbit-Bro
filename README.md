# TURBBIT BRO!

两个角色，一个身体——兔子 BITT 骑在乌龟 TUBO 的壳上。一次操作，两个人共用：
**SHIFT 换人**，在 **海岸 → 水道 → 码头** 三段赛道上，把魔法师掉下来的东西追回来。

2D 侧视跑酷 · Godot 4.7 · 2026-12-01 提交版

---

## 玩法

- 自动前进；按住 **SHIFT** 在兔子和乌龟之间切换，谁被选中谁吃操作。
- **↑** 兔子：跳；乌龟：跃起（整组离水）　**↓** 兔子：趴低；乌龟：下潜
- **SPACE** 兔子落水后主动救援　**ESC** 暂停　**R** 重开
- 兔子被甩得越狠，**失控值**越高；满值会掉进水里，需要乌龟回去接。
- 海鸟、河蚌闸门、伏击鲨、浮木、章鱼触手、暴躁河豚群、鲨群三拍——每种障碍的正确答案都不一样：
  跳过去、趴下去、潜过去、或者两个人配合（先跳再换人潜）。

## 特色

- **共用身体**的双角色跑酷：换人本身就是核心动作，不是换皮肤。
- 手绘拆件骨骼动画（兔/龟各一套）、程序生成的水面与浪线。
- 动态障碍：潮汐礁、浮标、吊装货箱会随浪与节拍移动。
- 剧情节拍：鲨鱼露面、魔法师飞毯过场、区域名卡、鲨群老大喊话。
- 原始 BGM 五首（开场/正赛/菜单/结算/失败），尾部交叉淡入无缝循环。

## 运行 / 导出

```
Godot 4.7 → 打开 TURBBIT/project.godot → F5
```

导出预设已就绪（`TURBBIT/export_presets.cfg`）：

| 平台 | 目标 |
|---|---|
| Web | `build/web/index.html`（itch HTML 包） |
| Windows Desktop | `build/windows/TurbbitBro.exe`（pck 内嵌，单文件） |
| macOS | `build/macos/TurbbitBro.zip`（universal，未签名，包内含 `FIX-AND-OPEN.command` 解除隔离） |

## 仓库结构

| 路径 | 内容 |
|---|---|
| `TURBBIT/` | 游戏工程（场景、脚本、美术、音频、导出预设） |
| `TURBBIT/LESSONS/` | 制作规则与检查（本仓库自己的流程） |
| `TURBBIT/docs/` | 阶段报告与设计记录 |
| 根目录其他 `.md` | 项目早期的设计案与工作区复盘（历史资料） |

## 授权

- 游戏与美术、音频：**All Rights Reserved**，见 [`TURBBIT/LICENSE`](TURBBIT/LICENSE)。
- 第三方字体与依赖：[`TURBBIT/THIRD_PARTY.md`](TURBBIT/THIRD_PARTY.md)。
