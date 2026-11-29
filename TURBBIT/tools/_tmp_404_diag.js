const { chromium } = require('playwright-core');
const BASE = 'https://turbbit-bro-d9g2a2xh1229108f2-1463989963.tcloudbaseapp.com/20261127a/index.html';
(async () => {
  const browser = await chromium.launch({ channel: 'msedge', headless: true,
    args: ['--autoplay-policy=no-user-gesture-required', '--enable-unsafe-swiftshader'] });
  const page = await browser.newPage({ viewport: { width: 1280, height: 720 } });
  page.on('requestfinished', async (req) => {
    const r = await req.response();
    if (r && r.status() >= 400) console.log('BAD', r.status(), req.resourceType(), req.url());
  });
  page.on('requestfailed', (req) => console.log('FAIL', req.resourceType(), req.url(), req.failure() && req.failure().errorText));
  await page.goto(BASE, { waitUntil: 'load', timeout: 180000 });
  await page.waitForTimeout(12000);
  await browser.close();
})();
