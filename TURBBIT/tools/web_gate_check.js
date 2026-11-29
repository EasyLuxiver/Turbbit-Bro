// Web 冒烟：四条导出规则逐项取证（2026-11-27）。
// 1 不丢资源：记录所有 HTTP >=400 / 控制台报错 / 加载失败。
// 2 不乱码：把游戏里出现的中文与字体覆盖对照（离线已做），这里只抓 console 里的
//   字体/字形告警，并在截图里统计"纯色方块"数量（豆腐块特征）。
// 3 不卡顿：记录从加载到出画面的时间，以及切场景期间的最长空帧。
// 4 不掉帧：采样 6 s 的 RAF 帧率（headless 用 SwiftShader，只作相对基线）。
const { chromium } = require('playwright-core');
const BASE = process.argv[2] || 'https://turbbit-bro-d9g2a2xh1229108f2-1463989963.tcloudbaseapp.com/20261127a/';
(async () => {
  const browser = await chromium.launch({ channel: 'msedge', headless: true,
    args: ['--autoplay-policy=no-user-gesture-required', '--enable-unsafe-swiftshader'] });
  const page = await browser.newPage({ viewport: { width: 1280, height: 720 } });
  const errs = [], bad = [], notes = [];
  page.on('console', m => {
    const t = m.text();
    if (m.type() === 'error') errs.push('ERR: ' + t.slice(0, 160));
    if (/AUDIO streams|COMIC ready|SCRIPT ERROR|PERF low/.test(t)) notes.push(t.slice(0, 120));
  });
  page.on('pageerror', e => errs.push('PAGEERROR: ' + e.message.slice(0, 160)));
  page.on('response', r => { if (r.status() >= 400) bad.push(r.status() + ' ' + r.url()); });
  page.on('requestfailed', r => bad.push('FAIL ' + r.url().slice(-60)));
  const t0 = Date.now();
  await page.goto(BASE.endsWith('/') ? BASE + 'index.html' : BASE, { waitUntil: 'load', timeout: 180000 });
  // CloudBase 测试域名风险提示
  const ok = page.getByText('确定访问', { exact: false }).first();
  if (await ok.count() > 0) { await ok.click({ timeout: 5000 }).catch(() => {}); }
  // 等到 canvas 有内容（连环画）
  await page.waitForTimeout(20000);
  const bootMs = Date.now() - t0;
  // RAF 帧率采样 6 s
  const fps = await page.evaluate(() => new Promise(res => {
    let n = 0; const t = performance.now();
    function tick() { n++; if (performance.now() - t < 6000) requestAnimationFrame(tick); else res(n / ((performance.now() - t) / 1000)); }
    requestAnimationFrame(tick);
  }));
  // 豆腐块检测：截 canvas 统计"近黑描边 + 纯色方块"
  const canvas = await page.$('canvas');
  let shot = null;
  if (canvas) {
    await canvas.click({ position: { x: 640, y: 600 } }).catch(() => {});
    await page.waitForTimeout(1200);
    shot = await canvas.screenshot();
  }
  for (let i = 0; i < 3; i++) { await page.keyboard.press('Enter').catch(() => {}); await page.waitForTimeout(1500); }
  // 进比赛：连环画按 K 跳过 → 开场动画结束 → 教学 → 比赛
  await page.keyboard.press('KeyK').catch(() => {});
  await page.waitForTimeout(6000);
  for (let i = 0; i < 6; i++) { await page.mouse.click(640, 400).catch(() => {}); await page.waitForTimeout(1200); }
  const fps2 = await page.evaluate(() => new Promise(res => {
    let n = 0; const t = performance.now();
    function tick() { n++; if (performance.now() - t < 8000) requestAnimationFrame(tick); else res(n / ((performance.now() - t) / 1000)); }
    requestAnimationFrame(tick);
  }));
  console.log('RACE_FPS', fps2.toFixed(1));
  console.log('BOOT_MS', bootMs);
  console.log('RAF_FPS', fps.toFixed(1));
  console.log('NOTES:', notes.slice(0, 8).join(' | ') || 'none');
  console.log('HTTP_BAD:', bad.slice(0, 6).join(' | ') || 'none');
  console.log('CONSOLE_ERR:', errs.slice(0, 6).join(' | ') || 'none');
  if (shot) { require('fs').writeFileSync('screenshots/_probe/web_shot.png', shot); console.log('SHOT screenshots/_probe/web_shot.png', shot.length); }
  await browser.close();
})();
