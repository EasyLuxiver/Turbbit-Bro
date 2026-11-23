# TURBBIT 音效核对表（2026-11-22）

用法：在 Audio Lab 里点 PLAY 逐条核对；“当前触发”=正式游戏代码里是否已经调用。

| ID | 文件 | 时长 | 游戏内触发 | 当前触发 | 音量偏移 | 核对重点 |
|---|---|---:|---|---:|---|---|
| `rabbit_jump_01` | `rabbit_jump_01.wav` | 0.43 s | 兔子起跳 / BRO OLLIE 蹬踏 / 开场跳上壳 | 是 | -4 dB | 使用最多；核对跳跃起音是否干脆、连跳不刺耳 |
| `rabbit_jump_02` | `rabbit_jump_02.wav` | 0.39 s | 备用跳跃 | 否 | — | 当前代码未触发；可留给二段跳/变体 |
| `rabbit_land` | `rabbit_land.wav` | 0.59 s | 兔子落回壳上 | 是 | -5 dB | 和 splash_big_02 区分：这是落壳，不是落水 |
| `turtle_leap` | `turtle_leap.wav` | 0.82 s | 乌龟跃起（↑） | 是 | -4 dB | 高墙/鲨鱼都要用；核对起跳与最高点 |
| `turtle_dive` | `turtle_dive.wav` | 0.74 s | 乌龟开始下潜（↓） | 是 | -10 dB | 连续下潜已在代码里 180 ms 限流；核对不糊 |
| `turtle_surface` | `turtle_surface.wav` | 0.78 s | 乌龟浮回水面 | 是 | -10 dB | 和 dive 成对；核对上浮尾巴 |
| `splash_big_01` | `splash_big_01.wav` | 0.72 s | 备用大水花 | 否 | — | 当前未触发；可给不同入水/乌龟落水 |
| `splash_big_02` | `splash_big_02.wav` | 1.28 s | 兔子真正落水 | 是 | -3 dB | 最重的水声；核对和失败/救援衔接 |
| `catch` | `catch.wav` | 0.39 s | 乌龟接住兔子 / 救援成功 | 是 | -3 dB | 正向反馈；不要听起来像失败 |
| `hit_soft_01` | `hit_soft_01.wav` | 0.48 s | 轻撞 / 教程危险提示 | 是 | -9 dB 等 | 轻撞与教程共用；核对音量不要盖过台词 |
| `hit_soft_02` | `hit_soft_02.wav` | 0.50 s | 第二种轻撞 | 是 | 约 -4 dB | 和 hit_soft_01 区分材质 |
| `hit_hard` | `hit_hard.wav` | 0.94 s | 重撞 / 失败 | 是 | -4 dB | 失败页/重事故；核对尾音 |
| `shark_tell` | `shark_tell.wav` | 1.90 s | 鲨鱼出手前预警 | 是 | 约 -3~-4 dB | 1.05 s 预警窗口；核对预警点与出手点 |
| `shark_bite` | `shark_bite.wav` | 0.99 s | 鲨鱼咬中 | 是 | 约 -3~-4 dB | 接在 tell 后；核对咬合瞬态 |
| `oxygen_low` | `oxygen_low.wav` | 0.44 s | 氧气进入低/危险档 | 是 | -5 dB | 只在跨档时播；核对不重复烦 |
| `shift` | `shift.wav` | 0.31 s | 切人（预留） | 否 | — | 当前代码未触发；适合以后接 SHIFT 电击 |
| `finish` | `finish.wav` | 1.42 s | 冲过终点 | 是 | -2 dB | 结算前唯一长音；核对不压旁白 |
| `ui_confirm` | `ui_confirm.wav` | 0.49 s | 菜单/暂停/结算按钮 | 是 | -4~-6 dB | 最高频 UI 音；核对不刺耳 |

## 备注

- 3 个未触发：`rabbit_jump_02`、`splash_big_01`、`shift`。
- 当前没有 BGM/环境声；Audio Lab 的 LOAD MUSIC 可以加载你们的音乐做叠加试听。
- 正式游戏里 SFX 统一再降 4 dB（`AudioManager.MASTER_DB`），UI 音不降。
