const { chromium } = require('playwright');

(async () => {
  const browser = await chromium.launch({
    channel: 'msedge', headless: true,
    args: ['--autoplay-policy=no-user-gesture-required']
  });
  const page = await browser.newPage({ viewport: { width: 1280, height: 720 } });
  const logs = [];
  page.on('console', m => logs.push('CONSOLE ' + m.type() + ': ' + m.text()));
  page.on('pageerror', e => logs.push('PAGEERROR: ' + e.message));
  page.on('requestfailed', r => logs.push('REQFAIL: ' + r.url() + ' ' + (r.failure()?.errorText || '')));
  await page.goto('http://127.0.0.1:8060/index.html', { waitUntil: 'load', timeout: 60000 });
  await page.waitForTimeout(12000);
  // Try to start: click canvas and press Enter.
  const canvas = await page.$('canvas');
  if (canvas) { await canvas.click({ position: { x: 640, y: 360 } }).catch(() => {}); }
  await page.keyboard.press('Enter').catch(() => {});
  await page.waitForTimeout(12000);
  if (canvas) { await canvas.click({ position: { x: 640, y: 360 } }).catch(() => {}); }
  await page.keyboard.press('Enter').catch(() => {});
  await page.waitForTimeout(8000);
  const info = await page.evaluate(() => {
    const c = document.querySelector('canvas');
    return {
      title: document.title,
      canvas: c ? { w: c.width, h: c.height, cssW: c.clientWidth, cssH: c.clientHeight } : null,
      statusText: document.body.innerText.slice(0, 800),
    };
  });
  console.log(JSON.stringify(info, null, 2));
  const interesting = logs.filter(l => /ERROR|WARN|AUDIO|SCRIPT|stream|failed|missing/i.test(l));
  console.log('LOG_COUNT', logs.length, 'INTERESTING', interesting.length);
  console.log(interesting.slice(0, 160).join('\n'));
  await browser.close();
})().catch(e => { console.error('FATAL', e); process.exit(1); });
