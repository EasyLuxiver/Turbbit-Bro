# 最终验收表（2026-11-21 · 第二轮）

| 项 | 状态 | 证据/说明 |
|---|---|---|
| 音效全量盘点 | PASS | 18 个 WAV，48kHz mono；peak/RMS 表见 FONT-AUDIO-REPORT |
| 音效事件接入 | PASS（有保留） | 菜单/跳跃/落壳/跃起/下潜/水花/碰撞/鲨鱼/救援/氧气/暂停/结算已接；finish/turtle_surface 有代码无日志；shift 未接（旧契约） |
| 音效堆叠/播放器 | PASS | 10 池、50ms 去重、hit 120ms 去重；audio_collision_after_guard.log |
| 暂停/恢复/场景切换 | PASS（有保留） | set_paused/stop_all；暂停 UI 音可播；音频尾部未真人验证 |
| 开场分镜 5 次冷启动 | PASS | intro_run1..5.log：exit 0/sfx 5/cap 1/err 0 |
| 漫画→菜单 | PASS | 压黑 0.42s + 菜单同色 0.38s 淡入 |
| 菜单→分镜 | PASS | 菜单 0.38s 淡出 + 黑缝打开 + 药水闪光 |
| 分镜→教学→比赛 | PASS | 分镜淡出、教学 0.38s 淡入、race_fade_in |
| 开场音画同步 | PASS | turtle_leap/splash/rabbit_jump/rabbit_land 日志 |
| Z1 海岛/树不被挡 | PASS | Z1 全景基准 -290；z1_1600x900.png |
| 三区滚动/视差/无顶部截断 | PASS | z1/z2/z3 三分辨率；contact_zones_3x3.png |
| Z1→Z2 无双曝/洗场 | PASS | boundary_contact.png；320px 淡出+340px 洗场 |
| 水线动画/水下噪声流动 | PASS（有保留） | water_flow.gdshader；clean_z1/z2/z3；非手绘纹理 |
| 水面不脏/不透明 | PASS | 干净三段实色 + 极淡流动线 |
| Z2 码头最终质感 | **DEFERRED_TO_ARTIST** | AI 6 seed 仍重复；保留滚动架构 + 冷色 tint |
| 手绘水层 | **DEFERRED** | 当前着色器噪声；手绘水纹交美术 |
| UI 白框/宽度/箭头/对比度 | PASS | contact_ui.png |
| HUD 小纸卡/完整键帽 | **DEFERRED** | 回退干净卡；小纸卡交美术 |
| 标题字体/授权 | PASS | Apache 2.0 确认；LICENSE/NOTICE；子集 0.87MB |
| 1280 字号 | PASS（有保留） | 0.8 缩放仍偏小 |
| 角色接触阴影 | PASS（轻量） | _draw_contact_shadows |
| 黑盒/绿环占位 | PASS（占位消除） | DIVE_GATE 暖石；食物环海藻 |
| 鸟/鲨/浮木/高墙最终剪影 | **DEFERRED_TO_ARTIST** | 程序/cutout |
| 漫画角色/道具 | **DEFERRED_TO_ARTIST** | 三格背景已换海岛；角色仍程序形状 |
| 性能 60 FPS / ≤5% | PASS | 153.3/152.4/152.8，-0.1/-3.1/-3.7% |
| 玩法/关卡/碰撞/数值 | 未改 | 仅表现/音频/字体/着色器 |
| best.json | PASS | 296.63 / -1 / 54 |
| 现有测试 | 有既有失败 | 未改判据；见 ART-TEST-RESULTS/旧报告 |
| 独立复检/真人试玩 | **NOT_VERIFIED** | 只有本轮自检、日志和截图 |
| 导出/构建/部署/Git | 未做 | 按任务书 |

## 结论

音效接入、开场过渡、水面流动/干净化、Z1 树木、UI 白框/宽度/箭头/标题字体、性能与边界已完成并有证据。
Z2 码头最终质感、手绘水层、HUD 小纸卡、鸟/鲨/浮木/高墙最终剪影、漫画角色、`finish`/`turtle_surface` 日志、`shift` 契约、独立复检仍未闭合，已进 ART-DEFERRED.md / ARTIST-HANDOFF.md。

## 第三轮补充（2026-11-21 晚）

- 已通过：`menu_v2_probe`（窗口化 15/15）、`stage13_tutorial_flow`（窗口化 9/9）、`stage29`、`stage56`、`stage19`。
- 文案预期过期（新文案按制作人要求保留，未改测试）：`stage4_bilingual`、`stage4_hud_score`、`stage7_food_readability`、`stage12_tutorial_state`（旧门槛 x=4800）。
- 本轮之前已存在的失败：`stage3_selftest`、`stage6_shark_ambush`、`stage22_coupling`、`stage4_flow`、`stage4_menu_input`。
- 未做真人试玩；截图/数值通过不等于制作人验收。
- 详细证据与保留项：`ROUND3-Z2-WATER-UI.md`、`VISUAL-RECHECK.md` 第三轮表。
