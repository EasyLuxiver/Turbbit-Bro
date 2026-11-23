# AI 资产质量报告

判定：PASS / REJECTED / DEFERRED_TO_ARTIST / NOT_VERIFIED。

| 资产 | 结果 | 证据/原因 |
|---|---|---|
| Z1 海面全景 | PASS（有保留） | z1_*；有远岛/云/海面、可滚动；base -290 后棕榈完整露出 |
| Z2 码头全景 | PASS（架构）/ DEFERRED（质感） | z2_*；侧视、全高、滚动、无顶部截断；橙色店面重复、细节平 |
| Z3 落日礁岸 | PASS | z3_*；落日/礁石/暖水统一，无横切 |
| 背景滚动/视差 | PASS | 全景 p=0.08/0.05/0.048；parallax_loop.gif |
| Z1→Z2 过渡 | PASS | 320px 淡出 + 340px 水色洗场；boundary_contact.png |
| 水体 | PASS（有保留，第二轮） | 改 `water_flow.gdshader`：干净实色 + 噪声流动水线 + 动画水线；手绘纹理 DEFERRED |
| 浪冠 | PASS | 同朝向不镜像；Z3 暖色版本；无白边/黑边 |
| 菜单/暂停/结算按钮 | PASS | 透明底贴图，白框消失；420 宽统一 |
| 箭头/退出确认对比度 | PASS | ←/→ 小纸按钮；quit body 深棕 |
| HUD 卡片 | PASS（回退） | 纸面 9-slice 在 196px 太破，回退干净奶油卡；小纸卡 DEFERRED |
| HUD 键帽 | PASS（部分） | 纸面小 9-slice + 字体渲染；未用烘焙文字的 sheet 键帽 |
| 标题字体 | PASS | 犬仓丘丸只做标题；正文/HUD 默认字体 |
| 字体授权 | PASS（第二轮） | 制作人确认 Apache 2.0；LICENSE/NOTICE 已保存；子集 0.87MB |
| 音效池 | PASS | 18 个 WAV 加载，无削波；AUDIO streams=18 |
| 音效接入 | PASS（有保留） | 已接菜单/跳跃/落壳/跃起/下潜/水花/碰撞/鲨鱼/救援/氧气/暂停/结算；finish/turtle_surface 有代码无日志；shift 未接 |
| DIVE_GATE 黑盒 | PASS（不再黑盒） | 暖石色 + 石缝 + 底部暗面；仍是方块，正式礁拱交美术 |
| 绿色食物环 | PASS | 改 seaweed_cut.png 海藻图，保留 ↑/» 提示 |
| 漫画三格背景 | PASS | 海岛图铺三格；角色仍是程序形状 |
| 鸟/鲨鱼/浮木/高墙 | DEFERRED | 仍是现有程序/cutout 表现 |
| 石头 | 不改 | 任务书要求保持现状 |

## 止损记录

- 背景：Z1 4 轮、Z2 6 个 seed、Z3 3 个 seed；Z2 最终质感仍未达精致，DEFERRED_TO_ARTIST。
- 字体：全量全局替换导致 HUD 数字难读，回退为标题专用；不是完整字体验收。
- UI 小纸卡：纸面 9-slice 在 196×116 上边缘过重，回退；小卡片交美术。
