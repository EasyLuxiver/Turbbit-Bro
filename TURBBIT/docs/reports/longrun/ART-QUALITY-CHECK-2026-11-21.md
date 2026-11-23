# TURBBIT 美术质量检查（2026-11-21）

依据：`docs/specs/ART-QUALITY-STANDARD.md`。结论只按证据写，未达标的不写“完成”。

## 结论速览

| 块 | 状态 | 判定 |
|---|---|---|
| A race 画面 | 部分 | 水/UI 有进展；背景没有真正分层；石头未处理；整体还不能当宣传图 |
| B UI 全界面 | 部分 | HUD/菜单/暂停/结算已奶油化；参考图组件/头像/剩余界面未覆盖 |
| C 起跳/落壳动画 | 部分 | art preview 有 demo；真实 race 未接入；自检帧已出；未做独立复检 |
| D 水面 | 部分 | A 色、连续浪、深浅/光柱/粒子/气泡已加；仍偏平，未到游戏级 |
| 素材质量检查 | 本文件 | 见下 |

## 1. 水面

- 证据：`screenshots/art-preview.png`。
- 已做：A 档提亮；每条浪一张拉满屏，消除平铺“一块一块”；水面反射、光柱、远/中/近粒子、焦散、上升气泡。
- 不达标：
  - 水下仍以大块渐变为主，近/中/远层次有了但不强；没有远景剪影/海底/鱼群等真正深度内容。
  - 波浪是拉伸原图，形状与制作人早前“别改形状”的要求有冲突；已记入 `ART-DEFERRED.md` 待复核。
  - 未做真正的 shader 水面/水面法线；仍是程序化 `_draw`。
- 结论：**有进步，不交付。**

## 2. UI

- 证据：`screenshots/art-preview.png`、`stage0_menu.png`、`stage4_pause.png`、`stage4_result.png`。
- 已做：HUD 奶油卡片/棕描边/12px 条；菜单奶油面板 + 透明 LOGO + 奶油按钮；暂停奶油 + 棕字；结算奶油 + 棕字。
- 不达标：
  - 参考图里的 HUD 头像、条纹条、键帽/图标组件没有大规模接入；HUD 仍是简化状态条。
  - 未覆盖失败/终点/教学/开场等剩余界面（漫画有现成画，不动）。
  - 没有 9-slice 参考面板/纸纹；目前是原生 StyleBox 近似。
- 结论：**风格统一了，组件化和剩余界面未完成。**

## 3. 角色与动画

- 证据：`screenshots/anim/rig_00..13.png`、`screenshots/anim/_zoom_strip.png`、`screenshots/anim/_jump.gif`。
- 已做：art preview 里加入起跳趋势、空中、落壳下蹲、Q 弹回稳；大臂+小臂整体抬；左手弯着整条抬；躯干压缩/拉伸；壳下沉；无新增大腿件。
- 不达标：
  - 只在 `--art-preview` 演示，真实 race 仍走旧程序化绘制；未接入主流程。
  - 没有独立复检；帧条肉眼未见明显脱节/穿模，但未做 2× 关键帧逐项检查。
  - 真正网格蒙皮未做；当前是 cutout 缩放/压缩。
- 结论：**demo 成立，交付未成立。**

## 4. 背景

- 证据：`screenshots/art-preview.png`。
- 已做：背景只加了 ±52px 的有界慢漂移；水和粒子有视差。
- 不达标：没有远/中/近三层真正分层滚动；背景仍是 screen-locked 单条带；没有 ComfyUI 扩图/远层/前景层。
- 结论：**分层滚动未完成。**

## 5. 障碍/石头

- 石头：制作人本轮明确不做；保持现状。
- 海藻/珊瑚/小石头/浮标：未开始；ComfyUI server 正在启动，模型/节点齐全，未生成。
- 结论：**未做。**

## 6. ComfyUI 工具

- 本地：`D:\ComfyUI_Studio\Models` + 自定义节点（Anima-LLLite、GGUF、Krea2、Manager、See-through、IPAdapter 等）齐全；不重复下载。
- 现状：server 启动中（batch 进程 `python.exe main.py --windows-standalone-build` 在跑），尚未监听 8188；启动完成后先做海藻/UI 小样。
- 结论：**工具可用性待确认。**

## 7. 下一步（按质量线）

1. 水面：真正远/中/近深度层（远景剪影/海底/光柱/前景），再判是否到游戏级。
2. 背景：三层视差/无横切，需要 ComfyUI 扩图或现成层。
3. 动画：真实 race 接入 + 独立复检。
4. UI：参考图组件/头像/剩余界面。
5. 障碍：ComfyUI 生成海藻等小样，不合格标注。

## 8. 2026-11-21 03:40 追加

- ComfyUI server 已启动（batch），生成并接入：
  - 海藻 `art_source/ui/generated/seaweed_cut.png`：风格/描边/绿色与角色同族，作为前景装饰，无碰撞；可接受。
  - 珊瑚 `art_source/ui/generated/coral_cut.png`：原图粉/橙过饱和，已降饱和；小尺寸前景；颜色仍偏艳，待制作人复核。
  - 证据：`screenshots/art-preview.png`。
- 失败页 `screenshots/feel15-fail.png`：暗色水下 + 奶油按钮；角色是灰色程序化 blob，不是拆件角色，和主角色/背景不同族；UI 参考里的失败插画未接入。**未达标。**
- 背景：仍只做有界慢漂移（±52px），没有真正远/中/近三层；**未达标。**
- 动画：art preview demo 帧 `screenshots/anim/_zoom_strip.png`；真实 race 未接入；独立复检进行中。
- 水面：加入海藻/珊瑚/气泡/焦散/光柱后深度更好；仍是程序化 2D，未到“游戏级水面”最终判定。

## 9. 2026-11-21 03:55 追加：真实 race 与失败页

- 真实 race 已改用 cutout 角色（不再只在 art preview）：`screenshots/stage4_race.png`。
  - 角色质量明显好于旧程序化；但 Z1 背景/水面仍是平色条带，和拆件角色不同族；**Z1 未达标**。
  - 真实 race 的 jump 还没接状态驱动；仍是跟随位置，动作趋势只在 art preview demo。
- 失败页已改用 cutout 兔子/乌龟，去掉灰色 blob：`screenshots/feel15-fail.png`。角色与主游戏同族；失败页情绪/构图仍简单，背景仍是程序化。
- ComfyUI 海藻/珊瑚已接入 art preview；真实 Z1 未接。
- 独立动画复检仍在跑；未拿到结果前不算通过。

## 10. 2026-11-21 04:10 追加：独立复检与修正

- 独立复检发现 blocker：旧 demo 的上升太慢、落地一帧掉下、无预备/空中、脚粘壳。
- 已修正：跳跃高度 220 local（屏幕约 88px）、加入预备/落地压缩/Q 弹、捕获从 cycle 起点开始；新帧条 `screenshots/anim/_zoom_strip2.png`。
- 独立复检已重新发出，等结果；未出结果前 C 不算通过。
- 真实 race 已改用 cutout 角色，并加 state 驱动的起跳/落地手臂/压缩/壳下沉（不改玩法）；`screenshots/stage4_race.png`。
  - 真实 race 的 Z1 背景和水面仍是平色，和 cutout 角色不同族；Z1/Z3 背景仍未接；**A 未达标**。
- 失败页已换 cutout 角色；`screenshots/feel15-fail.png`。
- ComfyUI 海藻/珊瑚已接入 art preview；真实 Z1 未接。

## 11. 2026-11-21 04:35：复检通过 + Z1/Z3 背景

- 独立复检（第二次）：跳跃 blocker **已解除**；预备/快速起跳/~50px 空中分离/落地 squash/settle 都在；只剩循环接缝 ~12px 的 minor。
- ComfyUI 4x-AnimeSharp 放大 UI 参考里的 Z1 海滩 / Z3 礁石条带，接入真实 race；Z1 截图 `screenshots/stage4_race.png`。
  - Z1 镇子出来了，水面线加了白色泡沫；但镇子是水彩软笔，cutout 角色是厚描边平色，风格仍不完全同族。
  - Z1 水面仍是平色；Z2 的真实 race 背景/水面还没接；Z3 未实机截图。
- 真实 race cutout + state 驱动跳跃已接；未做真人/输入实机跳跃复检。
- 失败页 cutout 已接；ComfyUI 海藻/珊瑚在 art preview。
- 下一步：Z2 dock 真实背景、Z1 水面、风格统一、实机跳跃、UI 剩余。

## 12. 2026-11-21 05:30：真实 race 起跳通过（脚本证据）

- 原因：normal race 在 capture 时仍处于非 RUNNING/opening，物理 tick 提前 return；强制 RUNNING + 关 opening 后，真实输入路径（切兔子 + UP）触发了 launch。
- 证据：`screenshots/anim_real/_strip3.png`（14 帧，真实 mount AIRBORNE / rabbit JUMPING，兔子明显离壳、空中、落回）。
- 仍只做了脚本 capture；真人输入玩测未做。真实 C 从“未通过”改为“有脚本证据，待真人玩测”。
