# 网页版试玩部署

## 最新版（2026-11-22）

- 链接：**https://turbbit-bro-d9g2a2xh1229108f2-1463989963.tcloudbaseapp.com/20261122d/**
- 内容：失控条新样式、兔子/乌龟配色、教学龟壳（sheets/龟壳.png）、K 跳过移至右上、开场字幕改用完整 Noto、兔子站位上移、受击分开闪、Z2/Z3 箱子改浮标、鲨群后摇加安全距、贴图缓存/场景预热。
- 说明：这个目录直接读同目录 `index.pck` / `index.wasm`，不依赖旧 gh-pages CDN；PCK 约 74 MB，WASM 约 38 MB（gzip 传递约 10 MB）。
- 实测：Edge headless GPU RAF 130 FPS；本地连续下潜 stage82 104–108 FPS。
- 国内测试域名首次打开会提示“确定访问”，点一次即可。

## 国内链接（CloudBase）

- 最新版（鲨群三拍换序 + 咬合统一）：**https://turbbit-bro-d9g2a2xh1229108f2-1463989963.tcloudbaseapp.com/20261120y/**
  （2026-11-20，第一拍普通鲨左下→右上、第二拍胖鲨从背后扑兔子、第三拍老大压轴；咬合只看身体在不在嘴里；胖鲨加肥、去掉鳃纹；两小弟改侧视沿轨迹扑）
- 上一版（HUD 气泡/拳头图标 + 先回满再还债）：**https://turbbit-bro-d9g2a2xh1229108f2-1463989963.tcloudbaseapp.com/20261120x/**
  （2026-11-20，氧气/体力改 HUD 三图标；欠债在满上限后还；低氧才显示头顶气泡）
- 上一版（水面还债 + 跃起 60% 恢复）：**https://turbbit-bro-d9g2a2xh1229108f2-1463989963.tcloudbaseapp.com/20261120w/**
  （2026-11-20，欠债在巡航水面 5/s 还；跃起时恢复降到 60%）
- 上一版（透支扣氧 + 欠债段）：**https://turbbit-bro-d9g2a2xh1229108f2-1463989963.tcloudbaseapp.com/20261120v/**
  （2026-11-20，透支不再自动上浮；透支时氧气下降；体力条末端显示暗红欠债段）
- 上一版（透支欠债 + 切换锁）：**https://turbbit-bro-d9g2a2xh1229108f2-1463989963.tcloudbaseapp.com/20261120t/**
  （2026-11-20，0 格可透支 25；欠债压低上限、水面还、海藻清；不再翻肚）
- 上一版（消耗 10/16/24/32）：**https://turbbit-bro-d9g2a2xh1229108f2-1463989963.tcloudbaseapp.com/20261120s/**
  （2026-11-20，消耗按 80/40/20 分档，满条潜到底约 6 秒）
- 上一版（恢复 5/10/15/18）：**https://turbbit-bro-d9g2a2xh1229108f2-1463989963.tcloudbaseapp.com/20261120r/**
  （2026-11-20，0→5、40→10、80→15、100→18；空回满约 9.7 秒）
- 上一版（5/10/20/25）：**https://turbbit-bro-d9g2a2xh1229108f2-1463989963.tcloudbaseapp.com/20261120q/**
  （2026-11-20，0→5、40→10、80→20、100→25；空回满约 9 秒）
- 上一版（10/15/25/30）：**https://turbbit-bro-d9g2a2xh1229108f2-1463989963.tcloudbaseapp.com/20261120p/**
  （2026-11-20，0→10、40→15、80→25、100→30 每秒；空回满约 6 秒）
- 上一版（线性回速 10→40）：**https://turbbit-bro-d9g2a2xh1229108f2-1463989963.tcloudbaseapp.com/20261120o/**
  （2026-11-20，恢复 10→40/s 随当前体力；海藻回满）
- 上一版（体力 0–100 四档 + 翻肚）：**https://turbbit-bro-d9g2a2xh1229108f2-1463989963.tcloudbaseapp.com/20261120n/**
  （2026-11-20，80/40/20 三档减速减深；0 格翻肚；HUD 双方格）
- 上一版（双方格 HUD + 下潜档位）：**https://turbbit-bro-d9g2a2xh1229108f2-1463989963.tcloudbaseapp.com/20261120m/**
  （2026-11-20，两块方格：兔子失控/氧气，乌龟失控/体力；力竭不停；鲨鱼 220/240/260 速度不操作必中、做对必躲）
- 上一版（整块甲板 + 输入锁）：**https://turbbit-bro-d9g2a2xh1229108f2-1463989963.tcloudbaseapp.com/20261120k/**
  （2026-11-20，甲板一条实心板、木桩世界坐标固定；开头顶住 K 重复事件）
- 上一版（角色真正跳水）：**https://turbbit-bro-d9g2a2xh1229108f2-1463989963.tcloudbaseapp.com/20261120j/**
  （2026-11-20，根因：intro 重写后漏了 race.queue_redraw，角色位置在动但画面停在第一帧）
- 上一版：**https://turbbit-bro-d9g2a2xh1229108f2-1463989963.tcloudbaseapp.com/20261120i/**
  （2026-11-20，intro delta 上限 1/30 + 甲板整像素）
- 上一版（只加 delta 上限）：**https://turbbit-bro-d9g2a2xh1229108f2-1463989963.tcloudbaseapp.com/20261120h/**
  （2026-11-20，intro delta 上限 1/30；加载 race 场景的大 delta 不再跳过跳水表演）
- 上一版（K 跳过、去区域名）：**https://turbbit-bro-d9g2a2xh1229108f2-1463989963.tcloudbaseapp.com/20261120g/**
  （2026-11-20，Z1/Z2/Z3 背景、HUD、切区横幅都不再写区域名）
- 上一版（K 跳过）：**https://turbbit-bro-d9g2a2xh1229108f2-1463989963.tcloudbaseapp.com/20261120f/**
  （2026-11-20，K 跳过；ESC 留给暂停菜单；背景不再写区域名）
- 上一版（真实场景开场分镜 + 卡通入水）：**https://turbbit-bro-d9g2a2xh1229108f2-1463989963.tcloudbaseapp.com/20261120e/**
  （2026-11-20，开场直接用 race 真实角色与码头；同源加载，不再走 jsDelivr）
- 上一版（开场分镜 + 体力/走神/鲨鱼）：**https://turbbit-bro-d9g2a2xh1229108f2-1463989963.tcloudbaseapp.com/20261120a/**
  （2026-11-20，index.pck 3,935,664 B；开场分镜、乌龟三档体力/力竭停住+SPACE、乌龟走神 10s、鲨鱼锁点与躲避窗口、第 20 障碍换吊网、浮木收身修复、Z1→Z2 渐变加长）
- 上一版（救援 + 鲨群）：**https://turbbit-bro-d9g2a2xh1229108f2-1463989963.tcloudbaseapp.com/20261119k/**
  （2026-11-19，接触判定 + 鲨群咬点修复；CloudBase 版本目录，`index.pck` 3,816,920 B）
- 上一版救援修复：**https://turbbit-bro-d9g2a2xh1229108f2-1463989963.tcloudbaseapp.com/20261119j/**
- 根地址：**https://turbbit-bro-d9g2a2xh1229108f2-1463989963.tcloudbaseapp.com/**
- 环境：`turbbit-bro-d9g2a2xh1229108f2`（腾讯云开发国内站，体验版，静态托管 Online）
- 当前部署：FEEL-48 构建（2026-11-17，index.pck 2.81 MB / index.wasm 39.5 MB；CloudBase 同源加载）
- 首次打开会看到 CloudBase 测试域名风险提示：等 3 秒点 **“确定访问”**，之后进入游戏；同一浏览器之后不再提示。
- 默认域名是测试域名，有访问频率限制；长期稳定需要绑定已备案的自定义域名。
- 实测：`index.wasm` 39.5 MB，国内 CDN 下载约 **2.3 秒**（22 MB/s），MIME `application/wasm`；首屏含 4 秒提示页约 28 秒。
- 部署：`tcb hosting deploy <build/web> -e turbbit-bro-d9g2a2xh1229108f2 --verify`

## GitHub Pages（备用）

- 构建：Godot 4.7 Web（Compatibility / 单线程，无需 COOP/COEP）
- 产物：`TURBBIT/build/web/index.html` + `index.pck` + `index.wasm`
- 托管：GitHub Pages，分支 `gh-pages`（只放构建产物，不动源码分支）
- 地址：**https://easyluxiver.github.io/Turbbit-Bro/**
- 大文件：`index.wasm` / `index.pck` 走 jsDelivr（`testingcf.jsdelivr.net`，国内比 github.io 快）；
  25 秒无进度或加载失败会自动切回同源（GitHub Pages）重试
- 实测：公网首屏 30 秒（wasm 9.1 MB / pck 2.1 MB，桌面 Edge headless）

## 本地复现

```
D:\Godot_v4.7-stable_win64_console.exe --headless --path D:\GAMESTUDIO\TURBBIT ^
  --export-release "Web" "D:\GAMESTUDIO\TURBBIT\build\web\index.html"
python -m http.server 8060 --directory D:\GAMESTUDIO\TURBBIT\build\web
```

浏览器打开 `http://127.0.0.1:8060/index.html`，点画面按 Enter。

## 重新导出后

导出会重写 `index.html`，需要重新打 CDN + 回退补丁：

```
python D:\GAMESTUDIO\.tools\webtest\patch_web.py D:\GAMESTUDIO\TURBBIT\build\web\index.html
```

然后把 `build/web` 的产物复制到 `gh-pages` 分支（不放 `_shots`、`*.import`、`*.gz`）。

## 关键设置

- `project.godot`：`renderer/rendering_method.web="gl_compatibility"`
- 导出预设 `Web`：`variant/thread_support=false`，`exclude_filter` 与 Windows 包一致
- 中文：打包 `assets/fonts/NotoSansSC-Turbbit.otf`（Noto Sans CJK SC 子集，约 253 KB，OFL）
  - Web 无系统字体回退，默认字体不含中日韩字形，必须打包
  - `Locale._ready()` 在 Web 上把它设为默认字体；`CanvasLayer` 会截断主题继承，因此给挂在 `CanvasLayer` 下的根 Control 直接装主题
- `index.wasm` 39.5 MB；gzip 后 10.1 MB，供需要 25 MB 单文件上限的托管使用

## 平台范围

- Windows / macOS / Linux 的 Chrome、Edge、Safari（WebGL2）
- 键盘操作；不支持触屏 / 手机
- 首次加载需要下载 wasm，之后有浏览器缓存

## 已知限制

- CloudBase 默认域名会先显示测试域名风险提示，需点一次“确定访问”；有频率限制，长期给队友玩需要备案自定义域名
- GitHub Pages 在国内的速度取决于线路；国内优先用上面的 CloudBase 链接
- Web 版没有做移动端适配
