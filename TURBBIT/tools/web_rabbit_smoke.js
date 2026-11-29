const { chromium } = require('playwright-core');

(async () => {
  const browser = await chromium.launch({
    channel: 'msedge', headless: true,
    args: ['--autoplay-policy=no-user-gesture-required', '--enable-unsafe-swiftshader']
  });
  const page = await browser.newPage({ viewport: { width: 1280, height: 720 } });
  const logs = [];
  page.on('console', m => { if (m.type() === 'error') logs.push('CONSOLE: ' + m.text()); });
  page.on('pageerror', e => logs.push('PAGEERROR: ' + e.message));
  page.on('requestfailed', r => logs.push('REQFAIL: ' + r.url()));
  await page.goto('http://127.0.0.1:8060/index.html', { waitUntil: 'load', timeout: 60000 });
  await page.waitForTimeout(12000);
  const canvas = await page.$('canvas');
  if (canvas) await canvas.click({ position: { x: 640, y: 360 } }).catch(() => {});
  // 连环画三格 + 开场：连按 Enter，间隔 2.5 s
  for (let i = 0; i < 8; i++) {
    await page.keyboard.press('Enter').catch(() => {});
    await page.waitForTimeout(2500);
  }
  await page.waitForTimeout(6000);
  await page.screenshot({ path: 'screenshots/_web_rabbit_smoke.png' });
  console.log('LOGS', logs.length ? logs.join(' | ') : 'none');
  await browser.close();
})();
