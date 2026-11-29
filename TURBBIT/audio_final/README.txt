Turbbit Bro! — 游戏内音效成品包
生成：2026-11-28

【用法】
整个文件夹拷到 TURBBIT/assets/audio/，覆盖同名文件即可。
文件名 = 事件 ID，不需要改任何调用代码。

【格式】
wav：48kHz / 16bit / 单声道
intro_cheer.mp3：开场欢呼，原本就在项目里，未改动

【接入前必须做的一件事】
audio_manager.gd 里有 const ALLOWED_SFX := ["rabbit_jump_01", "catch"]
不把新的 ID 加进这个数组，放进去也一律静音。

【还缺的两个槽】
rock_bump   —— 兔子撞岩/河豚的老槽位
sluice_creak —— 乌龟撞水门的老槽位
这两个没有对应文件，建议在 race.gd 里改成：
  兔子 SURFACE_ROCK → buoy_hit（浮标）或 puffer_hit（河豚）
  乌龟 DIVE_GATE    → clam_hit（巨蚌）

【清单】
一、项目原有（12 + 开场）
  catch / fail_sting / hit_soft_01 / hit_soft_02 / oxygen_low / rabbit_jump_01 /
  rabbit_land / shark_bite / shark_tell / shift / turtle_dive / turtle_surface / intro_cheer.mp3

二、本轮新做（15）
  rabbit_jump 已存在，以下为新增或重制：
  turtle_leap / stamina_exhausted / zone_enter / finish / result_sting / rescue_fail /
  hit_hard / splash_big_02 / splash_small / ui_move / ui_pause / ui_resume /
  bird_screech / bird_dive / glass_break

三、碰撞音（7，按实际画面分材质）
  clam_hit 巨蚌 / shark_hit 礁鲨 / log_hit 浮木 / wall_hit 章鱼触手 /
  gull_hit 海鸥 / puffer_hit 河豚 / buoy_hit 浮标
