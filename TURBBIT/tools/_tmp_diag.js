const { chromium } = require('playwright-core');
const URL = 'https://turbbit-bro-d9g2a2xh1229108f2-1463989963.tcloudbaseapp.com/20261125a/index.html';
(async () => {
  const browser = await chromium.launch({ channel: 'msedge', headless: true });
  const page = await browser.newPage();
  page.on('response', r => console.log('RESP', r.status(), r.url().slice(0, 120)));
  const resp = await page.goto(URL, { waitUntil: 'commit', timeout: 60000 }).catch(e => { console.log('GOTOERR', e.message); return null; });
  console.log('DOC', resp && resp.status());
  await page.waitForTimeout(5000);
  console.log('TITLE', await page.title());
  const body = await page.evaluate(() => document.body ? document.body.innerText.slice(0, 120) : 'nobody');
  console.log('BODY', JSON.stringify(body));
  await browser.close();
})();
