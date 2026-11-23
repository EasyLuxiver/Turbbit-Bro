# TURBBIT Audio Lab（Godot 工程 · macOS）

给音乐同学：这是一个**独立 Godot 工程**，不玩关卡、不需要无敌，直接试听/叠加音效。

## macOS 打开方式

1. 安装 **Godot 4.7**（macOS 版）。
2. 解压 zip。
3. Godot 启动器 → **Import** → 选择解压目录里的 `project.godot` → Import。
4. 按 **F5** 运行。
5. 第一次打开会导入 18 个 WAV，几秒钟。
6. 不需要导出，也不需要 Windows 的 exe。

## 界面

- 每行一个音效：ID / 时长 / 游戏内触发 / **PLAY**
- **AUTO TOUR**：按顺序播全部 18 个
- **DEMO**：常用组合（切人→跳→跃→落壳→下潜→落水→鲨预警→咬中→接住→轻撞→终点）
- **LOAD MUSIC**：加载 ogg / wav / mp3，循环播放；再点 PLAY 在音乐上叠音效
- 左/右音量条：SFX / Music
- 不会进入游戏、不会触发失败或判定

## 文件

- `SFX-CHECKLIST.md` / `.csv`：**全部 18 个音频**的时长、触发、当前是否触发、音量、核对重点
- `AUDIO-EVENTS.md` / `.csv`：**全部代码调用点**（32 条），每条在哪个文件/行/函数、音量
- `audio/`：18 个原始 WAV
- `project.godot` / `AudioLab.tscn` / `AudioLab.gd`：工程本体

## 当前状态说明

- 游戏内障碍贴图是否替换**不影响音效调试**；声音由代码事件触发，和贴图无关。
- 当前 18 个音效中，`rabbit_jump_02`、`splash_big_01`、`shift` 还没有在正式代码里触发（预留给后续动作）。
- 游戏当前**没有 BGM/环境声**；用 LOAD MUSIC 可试听你们的音乐。
- 正式游戏里 SFX 会统一再降 4 dB；Audio Lab 默认按 -4 dB 播放。
