# TURBBIT 美术补完规划书

日期：2026-11-21
依据：`TURBBIT/docs/specs/ART-QUALITY-STANDARD.md`
状态：制作人已发令开始执行；执行从水面开始。

## 0. 目标

不是“做完清单”，是整张画面精致、统一：
- 水面是重点，必须游戏级；不绑定现有波浪图，允许重做。
- 背景不能被横切；要有前中后层次和分层滚动。
- 角色动作不能穿帮；默认无大腿，躯干蒙皮 + 压缩 + Q 弹小反震。
- UI 不能廉价；边框、基础 UI、排版与角色/背景同族，交互丝滑。
- 障碍能做就做，做不好就留白/保留并汇报；学会止损。

## 1. 工作方式

| 阶段 | 允许 | 禁止 |
|---|---|---|
| 准备 | 工具/模型盘点、裁切、ComfyUI 小样、测试场景 | 不改游戏脚本/场景/关卡/碰撞 |
| 执行 | 接入游戏、换水面/UI/背景、接入动画、回归 | 不改玩法/数值/碰撞；不导出/构建/部署/提交 Git |

每阶段先 `qc.py start` 写验收标准，结束 `qc.py mark` 附证据；FAIL/NOT_VERIFIED 不算完成。
每个检查点主动汇报：产出、证据、未过项、下一步；不过关不往下做。

**执行纪律（2026-11-21 制作人确认）**：只有制作人明确说“停”才停。
真岔路、质量止损、需要制作人决策：先写入 `TURBBIT/docs/specs/ART-DEFERRED.md` 保留，
然后继续做其他任务；只有所有任务都做完、或被明确叫停时才停。
检查点只汇报，不停工。**不要结束回合去等 cron**：cron 只是空闲兜底，不是工作节拍；
同一回合内连续执行到真检查点/阻断/明确停。会话内 cron 5 分钟兜底，12:57 阶段汇报；
会话/终端关闭或机器休眠时定时任务失效，这一点必须如实说明。

## 2. ComfyUI 本地资产（2026-11-21 盘点）

根目录：`D:\ComfyUI_Studio\Models`

| 类别 | 现有文件 |
|---|---|
| checkpoints | `cakemix_v1.safetensors`、`ltxv-2b-0.9.8-distilled-fp8.safetensors` |
| diffusion_models | `anima-base-v1.0`、`anima_aestheticV11`、`krea2_turbo_fp8_scaled`、`qwen-image-edit-multiple-angles-Q4_K_M.gguf` |
| controlnet | `anima-lllite-depth-1`、`anima-lllite-lineart-1`、`anima-lllite-pose-1` |
| loras | Starfall main/style/V2/V3、`cartoony_anime_anima_v1`、`outlined_anima_v1`、`QuadView_krea2_v1`、`snapref_v1a`、`epic_cinematic_anime_e12` 等 |
| text_encoders | Qwen2.5-VL-7B（mmproj/q4）、qwen3vl_4b_fp8、qwen_3_06b、t5xxl_fp8 |
| upscale_models | `4x-AnimeSharp`、`4xUltrasharp_4xUltrasharpV10`、`RealESRGAN_x4plus_anime_6B`、`Remacri_4x_foolhardy` |
| vae | `qwen_image_vae`、`sdxlVAE` |
| 空目录 | `ipadapter`、`clip_vision` |

**使用映射**
- 风格/重绘：Anima base/aesthetic + `cartoony_anima`/`outlined_anima`/Starfall LoRA。
- 改角度/局部重绘：Qwen-Image-Edit multiple angles。
- 线稿/深度/姿势约束：Anima LLLite ControlNet。
- 放大：4x-AnimeSharp / 4xUltrasharp / RealESRGAN anime / Remacri。
- 快速概念：Krea2 turbo + QuadView（按需）。
- UI/水面/障碍：优先裁切/程序化；需要纹理补全时用上述模型。

**不重复下载**
- 下载前先查 `D:\ComfyUI_Studio\Models` 对应类别和文件名/大小。
- 只补缺失项；已存在的不重复下载；自定义节点先查本地，缺才装。
- 记录新增文件、来源、版本；不上传素材到云端。
- 当前未发现 `custom_nodes` 目录；先用内置节点 + 现有模型，确需节点再补。

## 3. 验收标准

| 对象 | 硬标准 | 证据 |
|---|---|---|
| 水面 | A 档色标 ±3；亮度提升；近/中/远三层可读；无硬边/拼接/一块一块；背景无横切；60 FPS | 同机位双分辨率截图、色值采样、FPS |
| 背景/视差 | 三层速度；循环无接缝/跳变；无条带露边；比例/光照一致 | 循环 GIF、边缘截图 |
| UI | 与角色/背景同族；9-slice 不拉伸；双语不越界；四态；过渡 120–200 ms；无每帧 StyleBox；FPS 降幅 ≤5% | 双分辨率截图、2× 角部、过渡 GIF、FPS |
| 动画 | 四段趋势可读；无脱节/穿模/缝隙/飞脸；手臂整体；Q 弹过冲 3–6%、400 ms 稳定；蒙皮不撕线 | 帧条/GIF、自检表、独立复检、真机录屏 |
| 障碍 | 与角色同族；不抢读；无 AI 崩坏；不改碰撞 | 对照图、拒用记录 |
| 报告 | 每个 AI/裁切件写来源、尺寸、用途、通过/拒用原因 | 质量报告 |

## 4. 止损规则

- AI 件同一件最多 3 次；不对就拒用/保留裁切/占位，标注。
- 水面两版原型不过就降级更简分层，但仍须过“近中远景深/无横切/无拼接”；不能回平涂。
- UI 裁切分辨率不够就用 StyleBox + 角件；ComfyUI 补不上就标注，不硬用。
- 蒙皮两次撕裂就降级 cutout 压缩，写明“蒙皮未通过”，不冒充。
- 视差接缝修不好就减层/减速度，禁止横切。
- 检查点超 2 小时就砍低优先（额外障碍/次要界面），不砍质量和水面/UI/动画。
- 第一个动作不过自检就停，不批量生产。

## 5. 阶段提醒

| 检查点 | 时间 | 看什么 | 不过怎么办 |
|---|---|---|---|
| C0 | 开始 | 环境/模型盘点、规划 | 修正 |
| C1 | 水面原型 | A 档 + 近中远景深截图 | 修/降级 |
| C2 | UI 原型 | HUD/菜单/暂停/结算 | 修 |
| C3 | 动画 | 帧条/GIF/自检/复检 | 修/降级 |
| C4 | 打磨 | 双分辨率/过渡/FPS | 修 |
| C5 | 回归 | 测试/日志/QC | 修 |

## 6. 执行顺序

1. 水面 A + 近中远景深（当前）。
2. 背景补满 + 分层滚动/视差。
3. UI 核心：HUD、菜单、暂停、结算；边框/基础组件/排版。
4. 拆件动画：躯干蒙皮、压缩、Q 弹、起跳/落壳。
5. UI/障碍打磨；海藻/珊瑚/小石头/浮标。
6. 真机回归、FPS、QC、质量报告。

## 7. 本轮边界

- 不做漫画（制作人已有）、石头、跑/挥拳/踢腿、真正全身蒙皮、导出/构建/部署/Git。
- 原始素材只读；生成/裁切件放新目录。
