# 文案审计（2026-11-19）

制作人指出“下一跳更高 / 不吃也行”这类废话。这里把玩家可见文本全部过了一遍，
按问题分类列出，**除第 1 节已改的一条外，其余都等你给修改意见**。

角色点名（句首的乌龟/兔子/鲨鱼/老大）现在会换成头像，文字里的角色名自动去掉；
句子中间的保留原字，避免读成病句。

---

## 1. 已改（你明确点名的）

| key | 原文 | 现在 |
|---|---|---|
| opening.food | 海藻别浪费：乌龟 吃＝加速，兔子 吃＝下一跳更高。不吃也行。 | 海藻：乌龟吃＝加速，兔子吃＝跳得更高。 |

---

## 2. 事实错误（建议优先处理）

| key | 当前文本 | 问题 | 建议 |
|---|---|---|---|
| prompt.dual_beam、dual_bird、dual_rock、dual_tide_rock 及 `_on_turtle` 共 8 条 | “……或 SHIFT 乌龟下潜（耗氧，省一次换人）” | Phase 3 起**骑壳下潜不耗氧**（改扣体力），文案还在说耗氧 | 删掉“耗氧”，需要时改成“（耗体力）” |
| hint.shark_hit | 鲨鱼只咬壳 - 按 ↑ 跃起躲开 | 胖鲨撞的是兔子，不是“只咬壳” | “鲨鱼分三拍：老大和瘦鲨跃起，胖鲨蹲下” |
| hint.buoy_hit | 乌龟 撞上浮标/木箱 - 等它落下或跃起 | “等它落下”指浮标还是壳？读不懂 | “浮标会晃 - 看低点再跳” |

---

## 3. 废话 / 说教（建议删除或砍半）

| key | 当前文本 | 建议 |
|---|---|---|
| hint.snack | 海藻：SHIFT 决定谁吃；不吃不扣分 | 海藻：SHIFT 决定谁吃 |
| pause.food | 能量海藻：SHIFT 决定谁吃 — 乌龟吃 = 加速，兔子吃 = 下一跳更高；不吃不扣分 | 海藻：SHIFT 选谁吃。乌龟=加速，兔子=跳更高 |
| tutorial.step3 | 漂亮！别让另一个闲着！ | 漂亮！换人试试 |
| tutorial.done | 接下来，看你们的了。 | （删） |
| tutorial.fail | 别急，看看下一步该谁动。 | 别急，看提示 |
| lesson.combo | 干净通过，别撞。 | （删，或“干净过”） |
| feedback.log_smash | 浮木撞碎了——继续走！ | 浮木碎了 |
| feedback.rescue_auto | 水流把 兔子 推回壳上了……下次按 SPACE 更快 | 水流把兔子推回壳上 |
| feedback.rescue_auto_fail | 乌龟 还够不到——下潜靠近，或按 SPACE 追一把 | 够不到：下潜，或按 SPACE |
| feedback.waterlogged | 兔子 呛水了，气短——别再频繁掉水 | 兔子呛水了，气短 |
| feedback.turbo | 乌龟 加速！吞下去了！ | 乌龟加速 |
| feedback.turbo_switch | 乌龟 加速！这口喂得漂亮！ | 喂得漂亮，乌龟加速 |
| feedback.snack_rabbit | 兔子 吃了！下一跳更高！ | 兔子吃了：跳得更高 |
| hud.rabbit_boost | 兔子！下一跳更高 | 兔子：跳得更高 |
| hud.snack_cant | 海藻在前 · 现在够不到（回水面 / 落地再吃） | 海藻 · 现在够不到 |
| settings.note | 语言只换文字，不改玩法，也不影响比赛纪录。 | 语言只改文字 |
| result.antidote | 大表哥把解药丢过来：喝了。下次别让我下水捞你们。 | 大表哥：下次别让我下水捞你们 |
| feedback.showtime_reward_full | 漂亮！这下配合上了！ | 与 reward 重复，建议合并 |
| grade.D | 两个脑细胞，零配合！ | 是否保留这句吐槽，你定 |
| result.try_combo / try_snack / try_rescue | 三条“下次试试：……”长句 | 各砍到一句 |

---

## 4. 重复文案（同一个意思多处出现）

| 重复组 | 说明 |
|---|---|
| feedback.bro_pass 与 feedback.bro_combo | 都是“兄弟配合！” |
| feedback.showtime_reward 与 showtime_reward_full | 完全一样 |
| hud.showtime 与 hud.showtime_t | 都是“配合 {0}s” |
| feedback.bro_dive 与 combo.bro_dive | “兄弟下潜” |
| feedback.bro_ollie 与 combo.bro_ollie | “兄弟蹬墙” |
| feedback.relay_clever / relay_perfect | 只在“+50/+100”上不同，可保留 |

---

## 5. 含糊 / 术语不一致

| key | 当前 | 问题 |
|---|---|---|
| 多处 | 下一跳更高 / 兔子下一跳更高 / 跳更高 | “下一跳”指下一次起跳；建议统一成“跳得更高” |
| action.stay_high | 保持水面 | 玩家不知道“保持”是按键还是状态 |
| action.dive_through | 换人让壳沉 | “换人”换谁？ |
| world.grip | {0} 抓地 {1}% | “抓地”是什么资源？ |
| hint.motion | 这组会动 - 看准空隙再上 | “上”指跳还是冲？ |
| hint.dive_deep | 壳停得太深 - 浮木组合请先 ↑ 起跳再 SHIFT，下潜和上浮会自动完成 | 41 字，且与“必须按住 ↓”不一致 |
| pause.help_page_4 | 走神：没被控制的身体会走神；拖太久会漏电，把你电回它。切回去可叫醒 | “电回它”指强制换人，太绕 |
| state.RELAXED | 电流发麻 | 旧 drift 比喻，与新“走神”系统混用 |
| feedback.drift_warn_restless / mischief | 电流发麻 / 电流过载 | 同上 |
| hud.drift_effect_* | 开始走神 | 同一条 HUD 里两套比喻 |
| 术语 | 拱岩 / 水下拱岩 / 暗礁 / 礁石 / 潮汐岩 / 高墙 / 长墙 | 同一类障碍多种叫法，建议固定一套 |
| feedback.shark_boss 系列 | 老大 | 你刚把鲨鱼提示改图标；“老大”是否也换鲨鱼头像？ |

---

## 6. 过长（HUD 一行放不下，会换行挡画面）

| key | 长度 |
|---|---|
| hint.dive_deep | 41 字 |
| hint.motion_buoy / hoist / cargo / eel | 34–37 字 |
| prompt.relay_*（10 条） | 25–36 字 |
| prompt.dual_*（8 条） | 27–34 字 |
| pause.help_page_2/3/4/7 | 30–45 字 |
| fail.tip_oxygen / result.try_rescue | 30+ 字 |

---

## 7. 全量文本

见文末附录：455 条中文文案（key | 文本），按原顺序排列，方便你直接圈。

---

## 附录：全部中文文案

menu.title | TURBBIT BRO!
menu.subtitle | 兄弟俩，准备好接受训练了吗？
menu.best | 最佳 {0} 秒   连击 {1}
menu.no_record | 还没有纪录
opening.subtitle | 大表哥的水上训练挑战
opening.ready | 准备好，兄弟？
opening.hint | ↑ 跳跃    ↓ 趴低
opening.food | 海藻别浪费：乌龟 吃＝加速，兔子 吃＝下一跳更高。不吃也行。
opening.skip | 任意键跳过
menu.start | 回车  -  开始比赛
menu.settings | S  -  设置
menu.quit | Q / ESC  -  退出游戏
menu.language | 语言：简体中文
menu.start_game | 开始游戏
menu.producer | 制作人测试
menu.settings_button | 设置
menu.test_arena | 动态障碍测试场
arena.title | 动态障碍测试场
arena.type | 障碍类型
arena.spawn | 生成
arena.clear | 清除
arena.restart | 重新开始
arena.stands | 看台行为
arena.intervene | 赛道介入
arena.menu | 返回主菜单
arena.hint | 鼠标点击面板；障碍生成在龟兔前方 700 px。
menu.quit_button | 退出游戏
menu.keys | ↑↓ 选择   Enter 确认
comic.skip | 任意键跳过
comic.skip_next | 任意键下一格   ·   ESC 跳过
comic.1.narr | 上一次比赛，兄弟俩本来有机会赢。
comic.1.rabbit | 我就闭眼休息一下……
comic.2.turtle | 你倒是醒醒啊！
comic.3.narr | 大表哥决定亲自训练他们。
comic.3.cousin | 你们缺的不是速度，是默契！
comic.4.cousin | 特制能量蛋糕！嘿嘿！
comic.5.bros | 哇啊啊啊——！
comic.6.narr | 从那天起，他们偶尔会……换着来？
comic.6.rabbit | 等等，刚刚是我在动吗？
comic.7.cousin | 很好！现在，给我跑出兄弟默契！
comic.7.narr | 一场混乱又刺激的训练，正式开始。
tutorial.title | 大表哥的训练
tutorial.step1 | 兔子！看前面！
tutorial.step1_hint | 兔子：↑ 跳 / ↓ 趴低
tutorial.step1_hint_on_turtle | SHIFT 回 兔子：↑ 跳 / ↓ 趴低
tutorial.step2 | 乌龟！水里看你的！
tutorial.step2_hint | 换乌龟：↑ 跃 / ↓ 潜
tutorial.step2_hint_on_rabbit | 先 SHIFT 乌龟：↑ 跃 / ↓ 潜
tutorial.step3 | 漂亮！别让另一个闲着！
tutorial.step3_hint | ↑ 跳 → SHIFT → ↓ 潜
tutorial.step3_hint_on_turtle | SHIFT 回兔子：跳→换→潜
tutorial.step4 | 这次你们自己来！
tutorial.step4_hint | 用你刚学会的交接，自己过
tutorial.done | 接下来，看你们的了。
tutorial.skip | K 跳过教学
tutorial.fail | 别急，看看下一步该谁动。
quit.title | 要退出游戏吗？
quit.body | 还没冲线，退出后本局进度不会保留。
quit.yes | 退出
quit.no | 取消
menu.hint | SHIFT 换人    ↑ 兔子跳 / 乌龟跃起    ↓ 兔子趴低 / 乌龟下潜
settings.title | 设置
settings.language | 语言    L - 切换（当前：简体中文）
settings.back | ESC / S  -  返回
settings.back_button | 返回
settings.fullscreen_on | 全屏：开
settings.fullscreen_off | 全屏：关
settings.keys | ↑↓ 选择   Enter 确认   L 切换语言
settings.note | 语言只换文字，不改玩法，也不影响比赛纪录。
settings.web_note | 网页版：英文界面（未打包中文字体）。
settings.keys_web | ↑↓ 选择   Enter 确认
who.rabbit | 兔子
who.turtle | 乌龟
hud.speed | 速度    {0}
hud.cruise | 巡航
hud.boost | 加速
hud.turbo | 乌龟 加速中！
hud.rabbit_boost | 兔子！下一跳更高
hud.snack_ahead | 海藻在前 · 现在 {0} 吃
hud.snack_cant | 海藻在前 · 现在够不到（回水面 / 落地再吃）
hud.snack_preview | 海藻：兔子 ↑ 跳更高 / 乌龟 » 加速
hud.zone | 区域 {0}/3  {1}
hud.progress | 赛程 {0}/{1}
hud.surface | 浮上来了，正在回气
hud.emergency | 紧急上浮
hud.airborne | 空中——氧气不掉
hud.rescuing | 救援中 {0}s - 潜到兔子下面
hud.rescuing_air | 救援中 {0}s - 跃起接住
hud.rescue_return | 兔子回壳中 {0}s
hud.underwater | 水下——氧气在掉
hud.showtime | 配合 {0}s
hud.showtime_ready | 兄弟俩对上眼了
hud.showtime_banner | 乌龟 在演，SHIFT 换人
hud.control | 操控
hud.stamina | 力气 {0}
hud.stamina_release | 松开 ↓ 恢复体力
hud.stamina_recover | 体力恢复中
hud.control_now | 操控 {0} · SHIFT 换人
hud.acting | {0}
hud.standby_stable | 待命
hud.standby_risk | 待命 · 在晃
hud.drift_effect_rabbit | 空中修正 {0}% · 落点偏
hud.drift_effect_rabbit_light | 空中修正 {0}% · 开始走神
hud.drift_effect_turtle | 速度 {0}% · 壳在晃
hud.drift_effect_turtle_light | 速度 {0}% · 开始走神
hud.drift_recover_rabbit | 回神中 · 空中修正 {0}%
hud.drift_recover_turtle | 回神中 · 速度 {0}%
hud.rabbit_risk | 兔子 在晃 {0}%
hud.turtle_risk | 乌龟 在晃 {0}%
hud.coop_prepare | {0}  准备
hud.coop_now | {0}  现在！
hud.coop_missed | {0}  已错过
hud.coop_tag | 可 {0}
hud.coop_assist | 配合
hud.coop_release | 松开 ↓ 上浮接人！
feedback.waterlogged | 兔子 呛水了，气短——别再频繁掉水
hud.bond | 兄弟配合 {0}/{1}
hud.showtime_t | 配合 {0}s
state.RIDING | 骑乘
state.RECOVERING | 恢复中
state.RELAXED | 电流发麻
state.NO_POWER | 无动力
state.TOO_DEEP | 过深
state.SLIDING | 正在滑落
state.EDGE | 快掉了
state.STUNNED | 眩晕
state.SHOWTIME | 表演中
state.AIRBORNE | 空中
state.WAITING_CATCH | 落水 · 等接应
state.CRUISING | 巡航
state.BOOSTING | 加速
state.SURFACING | 上浮
state.DIVING | 下潜
state.CROUCHING | 趴低
state.GRIPPING | 抓紧
state.LEAPING | 跃起
state.DUNKED | 被浪压进水里
state.BELLY_UP | 翻肚皮
state.UNSTEADY | 轻微晃动
state.WOBBLING | 明显摇晃
state.FLIP_RISK | 要翻了
state.DAZED | 恍惚
state.SINKING | 下沉
state.DEEP | 过深
state.DANGER | 危险
state.UNCONSCIOUS | 昏迷
state.EMERGENCY | 紧急
state.JUMPING | 跳跃
state.FALLING | 下落
state.RESCUING | 救援
state.SAFE | 安全
state.LOW | 偏低
state.CRITICAL | 告急
state.EMPTY | 耗尽
accident.RABBIT_SLIP | 兔子滑落
accident.RABBIT_WATER | 兔子落水
accident.RABBIT_AIR | 兔子被抛到空中
accident.OXYGEN_OUT | 氧气耗尽
accident.TURTLE_REEF | 乌龟撞礁 / 下沉
accident.RABBIT_STUN | 兔子硬直
grade.S | 绝对好兄弟！
grade.A | 肌肉兄弟！
grade.B | 还算铁的哥们！
grade.C | 塑料兄弟情！
grade.D | 两个脑细胞，零配合！
zone.1.name | 阳光海岸
zone.2.name | 码头乱流
zone.3.name | 肌肉狂潮
zone.1.lesson | 区域 1 阳光海岸 - 学会跳、趴低、乌龟跃起和下潜
zone.2.lesson | 区域 2 码头乱流 - 吊网、鳗鱼、船闸，换对人才过得去
zone.3.lesson | 区域 3 肌肉狂潮 - 龟兔各走一条路，别靠连点
hazard.low_rock | 低岩
hazard.low_beam | 低梁
hazard.low_bird | 低飞海鸟
hazard.dock_beam | 码头横梁
hazard.shark | 鲨鱼
hazard.dive_gate | 水下拱岩
hazard.floating_log | 浮木
hazard.high_wall | 高墙
hazard.reef | 暗礁
hazard.reef_chain | 礁链
hazard.long_wall | 长墙
hazard.sink_gate | 下沉门
hazard.final_gate | 终点门
hazard.low_bar | 低杆
hazard.rock_beam | 岩石 + 横梁
action.jump_or_dive | 跳过去
action.crouch_or_dive | 趴下
action.leap | 乌龟 ↑ 跃起
action.dive | 乌龟 ↓ 下潜
action.jump_and_dive | 兔子跳 + 乌龟潜
action.stay_high | 保持水面
action.dive_through | 换人让壳沉
action.take_rabbit | 换给兔子
action.dont_jump | 别跳
action.jump_then_crouch | 先跳再趴
action.crouch_after_landing | 落地后趴下
lesson.rock | 跳过岩石——按 SHIFT 换到 兔子，再按 ↑ 起跳
lesson.beam | 趴低过梁——按 SHIFT 换到 兔子，再按 ↓ 趴低
lesson.reef | 暗礁在深处 - 贴着水面走
lesson.wall | 长墙——按 SHIFT 换到 兔子，壳会自己沉下去
lesson.sink_gate | 下沉门——兔子 掌舵时，龟壳会自己沉下去
lesson.airbar | 低杆——让 兔子 留在龟壳上
lesson.combo | 干净通过，别撞。
lesson.bird | 低飞海鸟——按 SHIFT 换到 兔子 趴低，乌龟 照常巡航
lesson.dock_beam | 码头横梁——按 SHIFT 换到 兔子 趴低过，龟壳不受影响
lesson.gate | 水下拱岩——按 SHIFT 换到 乌龟，按住 ↓ 潜过去
lesson.shark | 鲨鱼从下面冲上来——按 SHIFT 换到 乌龟，再按 ↑ 跃起
lesson.log | 浮木——兔子 先跳，按 SHIFT 换 乌龟 下潜；越过木尾松开 ↓ 上浮接人
hint.take_rabbit | 按 SHIFT 换到 兔子——这一下只有他能躲
world.zone_header | {0}  {1}
world.danger_depth | 危险深度
world.finish | 终点
world.finish_cousin | 大表哥：跑起来！别让我白等！
world.finish_cheer | 大表哥：这才叫兄弟默契！
world.safe_above | 跳上面
world.safe_below | 潜下面
world.current | 急流
world.dive_here | 潜下去
world.ollie | 跃墙
world.jump_here | 跳过去
world.blocked | 过不去
world.winch_up | 网升起 ↑
world.net_low | 网压低了
world.showtime_pop | 漂亮！
combo.bro_dive | 兄弟下潜
combo.bro_ollie | 兄弟蹬墙
world.paused | 已暂停
pause.title | 已暂停
pause.breath | 喘口气，兄弟。
pause.resume | 继续游戏
pause.restart | 重新开始
pause.menu | 返回主菜单
pause.keys | ESC 继续   R 重开   M 主菜单
pause.food | 能量海藻：SHIFT 决定谁吃 — 乌龟吃 = 加速，兔子吃 = 下一跳更高；不吃不扣分
pause.help | 帮助 / 操作说明
pause.help_title | 操作说明
pause.help_page_1 | SHIFT 换人：兔子 ↑ 跳 / ↓ 趴低；乌龟 ↑ 跃起 / ↓ 下潜
pause.help_page_2 | 低梁/海鸟/岩石切换兔子；礁拱/鲨鱼切换乌龟；浮木和高墙要两人接力
pause.help_page_3 | 兔子 头顶的气泡是氧气；氧气低时切换乌龟上浮，或让兔子吃海藻
pause.help_page_4 | 走神：没被控制的身体会走神；拖太久会漏电，把你电回它。切回去可叫醒
pause.help_page_5 | 海藻：SHIFT 切换谁吃——乌龟加速，兔子下一跳更高
pause.help_page_6 | 接力/连击：干净通过和精准动作会积累兄弟配合；有时会触发 SHOWTIME
pause.help_page_7 | 救援：乌龟下潜靠近落水的兔子；够不到按 SPACE 追一把
world.pause_hint | ESC 继续   SHIFT 换人   R 重开   M 主菜单
world.boost | 加速带
world.snack | 海藻
world.eat_now | 吃
world.grip | {0}   抓地 {1}%
center.zone | 区域 {0}  {1}
center.showtime | 兄弟合拍！
center.brotherhood | 兄弟情！
center.shows_over | 漂亮，收工！
center.finish | 冲线！  {0}  {1}
center.bro_full | 两人同时出事 —— 一起翻船！
center.bro_recover | 重新出发！
hint.air_low | 氧气偏低 - 换回乌龟就上浮
hint.air_critical | 氧气告急 - 马上换乌龟
hint.clean_pass | 干净通过  {0}/{1}
hint.pickup | 接住了！
hint.first_bro_dive | BRO DIVE：先跳，再 SHIFT 到乌龟按住 ↓
hint.boost | 加速带 - 操控乌龟时自动提速
hint.snack | 海藻：SHIFT 决定谁吃；不吃不扣分
hint.wave_hit | 壳翻了 - 稳住，等它自己翻回来
hint.buoy_hit | 乌龟 撞上浮标/木箱 - 等它落下或跃起
hint.shark_hit | 鲨鱼只咬壳 - 按 ↑ 跃起躲开
hint.gate_hit | 拱岩：按住 ↓ 潜到它下面再松
hint.wall_hit | 高墙：乌龟先 ↑ 跃起，兔子再蹬一下
feedback.clean | 漂亮！
feedback.bro_pass | 兄弟配合！
feedback.bro_dive | 兄弟下潜！
feedback.bro_ollie | 兄弟蹬墙！
feedback.bro_combo | 兄弟配合！
feedback.leap | 跃起！
feedback.leap_wait | 先浮上来再跃起
feedback.turbo | 乌龟 加速！吞下去了！
feedback.snack_rabbit | 兔子 吃了！下一跳更高！
feedback.turbo_switch | 乌龟 加速！这口喂得漂亮！
feedback.wave_hit | 壳被浪掀翻了！
bro.crouch | 趴下！
bro.down | 往下！
bro.leap | 跃起来！
bro.bonk | 别硬顶！先换人！
sleep.telegraph_rabbit | 兔子开始走神……
sleep.telegraph_turtle | 乌龟开始走神……
sleep.zap_switch | 我被电回来了！
sleep.zap_short | 漏电！意识被电回来了！
feedback.turtle_bonk | 咚！乌龟被弹回来了（{0}/{1}）
cousin.bonk_hint | 大表哥：别硬顶！先换人，再看清楚再按。
feedback.shark_boss | 老大来了——SHIFT 乌龟，等它冲上来再跃起
feedback.shark_boss_ready | 老大要冲了——SHIFT 乌龟，准备跃起
feedback.shark_boss_now | 现在——跃起！
feedback.shark_miss | 躲开了！
feedback.bird_poop | 乌龟 被海鸟排泄物砸到！
hint.bird_poop | 看落点预兆 - 潜开或换 兔子
feedback.buoy_hit | 乌龟 撞上浮标/木箱！
feedback.shark_hit | 鲨鱼从下面来的 - 壳翻了！
feedback.gate_hit | 没潜到位 - 壳撞上拱岩！
feedback.wall_hit | 没跃过墙 - 壳撞上去了！
feedback.stamina_empty | 我没力气了……先浮上来喘口气
feedback.dive_late | 下潜太晚 - 壳撞上浮木！
feedback.log_jump | 跳跃高度不对 - 撞上浮木！
hint.dive_late | 浮木：兔子起跳后 SHIFT 给乌龟，按住 ↓ 下潜；过木后松手上浮
hint.log_jump | 浮木：先按 ↑ 让兔子起跳，再 SHIFT 给乌龟
hint.dive_deep | 壳停得太深 - 浮木组合请先 ↑ 起跳再 SHIFT，下潜和上浮会自动完成
hint.motion | 这组会动 - 看准空隙再上
hint.motion_buoy | 系泊浮标：锚绳拴在海底，随涌浪起落 - 等它落到低点再跳
hint.motion_hoist | 吊装货箱：挂在码头吊钩上，跟着吊臂上下晃 - 看准它升起的那拍
hint.motion_cargo | 漂流货箱：从码头冲出来的货，随大浪浮沉 - 看准浪谷再跳
hint.motion_eel | 水渠鳗鱼：平时盘在水渠底，靠近时带电窜上来 - 提前跃起
feedback.log_smash | 浮木撞碎了——继续走！
feedback.rescue_ok | 接住了！兄弟！
feedback.rescue_reunion | 兄弟回来了！氧气也回了一口
feedback.rescue_miss | 没接住……兔子被冲回壳上
feedback.rescue_auto_interrupt | 兔子 又被冲走了——他还在水里
feedback.rescue_auto_fail | 乌龟 还够不到——下潜靠近，或按 SPACE 追一把
feedback.rescue_auto | 水流把 兔子 推回壳上了……下次按 SPACE 更快
feedback.shift_take | 换人——{0} 开始回神
feedback.shift_lock | 刚换过人，稍等一下
feedback.relay_clever | 接力漂亮 +50
feedback.relay_perfect | 完美接力 +100
feedback.showtime_reward | 漂亮！这下配合上了！
feedback.showtime_reward_full | 漂亮！这下配合上了！
feedback.drift_back | {0}回过神了
feedback.drift_warn_restless | {0} 电流发麻：{1}
feedback.drift_warn_mischief | {0} 电流过载：{1}
feedback.drift_lag_rabbit | 兔子 电流慢了半拍 - 跳跃延迟
feedback.drift_lag_turtle | 乌龟 电流慢了半拍 - 壳反应延迟
prompt.jump | ↑ 跳跃
prompt.crouch | ↓ 趴低
prompt.dual_beam | 低梁：兔子趴低，或 SHIFT 乌龟下潜（耗氧）
prompt.dual_beam_on_turtle | 低梁：乌龟下潜（耗氧），或 SHIFT 兔子趴低
prompt.dual_bird | 海鸟低飞：兔子趴低，或 SHIFT 乌龟下潜（耗氧）
prompt.dual_bird_on_turtle | 海鸟低飞：乌龟下潜（耗氧），或 SHIFT 兔子趴低
prompt.dual_rock | 礁石：兔子跳过，或 SHIFT 乌龟下潜（耗氧，省一次换人）
prompt.dual_rock_on_turtle | 礁石：乌龟下潜（耗氧），或 SHIFT 兔子跳过
prompt.dual_tide_rock | 潮汐岩：兔子看浪谷跳过（时机风险），或 SHIFT 乌龟下潜（耗氧）
prompt.dual_tide_rock_on_turtle | 潮汐岩：乌龟下潜（耗氧），或 SHIFT 兔子看浪谷跳
prompt.relay_shark3_beam3 | 连招：鲨鱼跃起 → 落下立刻 SHIFT 兔子趴低
prompt.relay_rock4_gate3 | 连招：跳过岩 → SHIFT 乌龟潜拱
prompt.relay_gate3_bird3 | 连招：出拱 → SHIFT 兔子趴低，或乌龟继续潜
prompt.relay_shark5_bird5 | 连招：鲨鱼退 → SHIFT 兔子趴低，或乌龟继续潜
prompt.relay_gate1_rock2 | 连招：拱下潜 → SHIFT 兔子跳过岩石
prompt.relay_rock6_gate4 | 提前换人：礁石后 3 秒是拱门——跳完立刻 SHIFT 乌龟，或直接潜过礁石
prompt.relay_gate6_log5 | 连招：拱下潜 → 立刻 SHIFT 兔子跳 → SHIFT 乌龟潜（浮木）
prompt.relay_log5_bird6 | 连招：浮木落地 → SHIFT 兔子趴低，或继续乌龟下潜
prompt.relay_log7_rock10 | 连招：浮木落地 → SHIFT 兔子跳过岩石
prompt.relay_shark9_bird8 | 连招：鲨鱼退 → SHIFT 兔子趴低，或继续乌龟下潜
prompt.relay_gate8_bird9 | 连招：出拱 → 立刻 SHIFT 兔子，处理下一组
hint.relay_fail_gate1_rock2 | 连招断在换人：出拱后换兔子跳过，不要继续潜水
hint.relay_fail_shark3_beam3 | 连招断在换人：鲨鱼落下后立刻 SHIFT 兔子趴低
hint.relay_fail_rock4_gate3 | 连招断在换人：跳过岩后立刻 SHIFT 乌龟潜拱
hint.relay_fail_gate3_bird3 | 连招断在换人：出拱后换兔子趴低，或继续乌龟潜
hint.relay_fail_shark5_bird5 | 连招断在换人：鲨鱼退后换兔子趴低，或继续乌龟潜
hint.relay_fail_rock6_gate4 | 连招断在换人：礁石后马上要下潜；提前 SHIFT 乌龟，或一开始就潜过礁石
hint.relay_fail_gate6_log5 | 连招断在换人：下拱后先 SHIFT 兔子跳，再 SHIFT 乌龟潜
hint.relay_fail_log5_bird6 | 连招断在换人：浮木落地后立刻 SHIFT 兔子趴低，或让乌龟继续潜
hint.relay_fail_log7_rock10 | 连招断在换人：浮木落地后立刻 SHIFT 兔子跳过
hint.relay_fail_shark9_bird8 | 连招断在换人：鲨鱼退后立刻 SHIFT 兔子趴低，或继续下潜
hint.relay_fail_gate8_bird9 | 连招断在换人：出拱后立刻 SHIFT 兔子处理下一组
prompt.rescue_shift | SHIFT 到 乌龟，下潜靠近；够不到按 SPACE 追
prompt.rescue_dive | 下潜靠近 兔子；够不到按 SPACE 追
prompt.rescue_leap_shift | SHIFT 乌龟 → 按 ↑ 跃起接住兔子
prompt.rescue_leap | 按 ↑ 跃起接住兔子
prompt.leap | 鲨鱼来了——SHIFT 到 乌龟，按 ↑ 跃起
prompt.dive | 拱岩下面有路——SHIFT 到 乌龟，按住 ↓ 潜
prompt.combo | 浮木——↑ 跳 → SHIFT → ↓ 潜
prompt.ollie | 高墙——SHIFT 到 乌龟，↑ 跃起 → SHIFT → ↑ 蹬
prompt.jump_from_turtle | SHIFT 回 兔子 → ↑ 跳
prompt.crouch_from_turtle | SHIFT 回 兔子 → ↓ 趴低
prompt.leap_on_turtle | 鲨鱼冲上来了——↑ 跃起
prompt.dive_on_turtle | 拱岩下面就是通道——按住 ↓ 潜
prompt.combo_from_turtle | SHIFT 到 兔子 → ↑ 跳 → SHIFT → ↓ 潜
prompt.ollie_on_turtle | 高墙——↑ 跃起 → SHIFT 到 兔子 → ↑ 蹬
prompt.net | 屋顶吊网压下来——↓ 趴低，从网底下过
prompt.net_from_turtle | 吊网只压 兔子 这一层——按住 ↓ 潜过去
prompt.eel | 水渠鳗鱼会从底下窜上来——SHIFT 到 乌龟，按 ↑ 跃起
prompt.eel_on_turtle | 鳗鱼从底下窜上来了——↑ 跃起
prompt.sluice | 船闸只有 乌龟 潜得过去——SHIFT 到 乌龟，按住 ↓
prompt.sluice_on_turtle | 闸板下面就是通道——按住 ↓ 潜
banner.slip | 摔了！兔子 没抓住
banner.water | 扑通！兔子 落水
banner.stun | 咚！兔子 被撞晕
banner.hit | 哎哟！兔子 撞到了
banner.reef | 乌龟 撞上暗礁！
banner.oxygen | 没气了！紧急上浮
banner.pickup | 好接！
banner.rescue | 获救
fail.title | 我把兄弟弄丢了
fail.sub | 氧气见底了。\n乌龟 没能把他捞回来。
fail.reason_oxygen | 原因：氧气耗尽
fail.sub_bonk | 连续撞了 6 次。\n乌龟 晕过去了。
fail.reason_bonk | 原因：连续撞了 6 次，乌龟晕过去了
fail.line_bonk | 我让我的兄弟晕过去了。
fail.line_bonk_turtle | 我撞晕了……
fail.tip_bonk | 先换人，再看清楚障碍再按。
fail.tip_oxygen | 下次：先 SHIFT 乌龟上浮，或让 兔子 吃海藻补氧。
fail.again | 再来一次
fail.menu | 回主菜单
fail.hint | R / ENTER 再来一次 · M 回主菜单
result.title | 训练结束
result.antidote | 大表哥把解药丢过来：喝了。下次别让我下水捞你们。
result.time | 比赛时间              {0} 秒
result.total | 本局得分 {0}
result.passes | 障碍通过              {0}
result.table_item | 得分项目
result.table_count | 次数
result.table_points | 单次
result.table_subtotal | 小计
result.table_total | 总计
result.score_clean | 普通通过
result.score_precise | 精准动作
result.score_bro_dive | BRO DIVE
result.score_bro_ollie | BRO OLLIE
result.score_relay_perfect | 完美接力
result.score_relay_clever | 巧妙接力
result.score_snack_switch | 喂食切人
result.score_rescue_switch | 救援切人
result.score_guard_precise | 精准格挡
result.score_showtime | SHOWTIME
result.score_mistake | 失误
result.score_joint | 联合事故
result.score_floor | 0 分保底调整
result.try_combo | 下次试试：兔子 跳起来后按 SHIFT 让 乌龟 下潜（兄弟下潜）
result.try_snack | 下次试试：按 SHIFT 换到 乌龟，亲手把海藻喂给它
result.try_rescue | 下次试试：兔子 落水时 SHIFT 到 乌龟，下潜靠近；够不到再按 SPACE 追
result.mistakes | 失误                  {0}
result.next_goal_clean | 下一目标：S 需要 0 次失误（本局 {0} 次）
result.next_goal_score | 下一目标：S 需要 8000 分以上
result.best | 最佳时间 {0}   最低事故 {1}   最长连击 {2}
result.new_time | 新最佳时间！
result.new_streak | 新最长连击！
result.again | 再玩一次
result.menu | 返回主菜单
result.retry | R 再来一次    M 回主菜单    Enter 确认
feedback.od_ready_rabbit | 兔子 耳朵竖起 —— SHIFT 换走，让它弹！
feedback.od_ready_turtle | 乌龟 的龟壳开始旋转 —— SHIFT 换走，让它旋！
feedback.od_spring | 兔子 弹簧过载！
feedback.od_shell | 乌龟 旋壳过载！
feedback.od_end | 电流稳定了
result.cousin_S | 大表哥：这才叫兄弟默契！
result.cousin_A | 大表哥：有进步，再快一点！
result.cousin_B | 大表哥：还行，别只靠蛮力。
result.cousin_C | 大表哥：你们俩是在互相拖后腿吗？
result.cousin_D | 大表哥：至少没沉底，再来！
result.tubo_S | 兔子：我本来就很快。
result.bitt_S | 乌龟：是我把你带过去的。
result.tubo_B | 兔子：下一圈我跳得更高。
result.bitt_B | 乌龟：先把壳稳住吧。
result.tubo_D | 兔子：刚才那下不算。
result.bitt_D | 乌龟：算你头上。
feedback.guard_block | 挡下了！
feedback.guard_precise | 精准反击！+50
feedback.catch_start | 乌龟 冲过去接 兔子！
feedback.catch_fail | 没接住……
