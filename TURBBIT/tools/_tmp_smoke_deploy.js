const { chromium } = require('playwright-core');
const BASE = 'https://turbbit-bro-d9g2a2xh1229108f2-1463989963.tcloudbaseapp.com/20261125b/';
(async () => {
  const browser = await chromium.launch({ channel: 'msedge', headless: true,
    args: ['--autoplay-policy=no-user-gesture-required', '--enable-unsafe-swiftshader'] });
  const page = await browser.newPage({ viewport: { width: 1280, height: 720 } });
  const errs = [], notes = [];
  page.on('console', m => {
    const t = m.text();
    if (m.type() === 'error') errs.push('ERR: ' + t.slice(0, 160));
    if (/AUDIO streams|COMIC ready|SCRIPT ERROR/.test(t)) notes.push(t.slice(0, 120));
  });
  page.on('pageerror', e => errs.push('PAGEERROR: ' + e.message.slice(0, 160)));
  await page.goto(BASE, { waitUntil: 'load', timeout: 120000 });
  await page.waitForTimeout(4000);
  // CloudBase 测试域名风险提示：点“确定访问”
  const ok = page.getByText('确定访问', { exact: false }).first();
  if (await ok.count() > 0) { await ok.click({ timeout: 5000 }).catch(() => {}); console.log('CLICKED confirm'); }
  await page.waitForTimeout(40000);
  const canvas = await page.$('canvas');
  if (canvas) await canvas.click({ position: { x: 640, y: 360 } }).catch(() => {});
  for (let i = 0; i < 8; i++) {
    await page.keyboard.press('Enter').catch(() => {});
    await page.waitForTimeout(2500);
  }
  await page.waitForTimeout(4000);
  console.log('CANVAS', canvas ? 'yes' : 'no');
  console.log('NOTES:', notes.slice(0, 8).join(' | ') || 'none');
  console.log('ERRORS:', errs.slice(0, 5).join(' | ') || 'none');
  await browser.close();
})();
