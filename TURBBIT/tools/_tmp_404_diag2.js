const { chromium } = require('playwright-core');
const BASE = 'https://turbbit-bro-d9g2a2xh1229108f2-1463989963.tcloudbaseapp.com/20261127a/index.html';
(async () => {
  const browser = await chromium.launch({ channel: 'msedge', headless: true,
    args: ['--autoplay-policy=no-user-gesture-required', '--enable-unsafe-swiftshader'] });
  const page = await browser.newPage({ viewport: { width: 1280, height: 720 } });
  page.on('response', async (r) => {
    if (r.request().resourceType() === 'document') console.log('DOC', r.status(), r.url());
  });
  const resp = await page.goto(BASE, { waitUntil: 'load', timeout: 180000 });
  console.log('GOTO_STATUS', resp && resp.status(), 'URL', page.url().slice(-40));
  const title = await page.title();
  console.log('TITLE', title);
  const html = await page.content();
  console.log('HTML_LEN', html.length, 'HAS_CANVAS', html.includes('<canvas'));
  await page.waitForTimeout(8000);
  await browser.close();
})();
