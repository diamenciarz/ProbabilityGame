// Rasterises SVG files or HTML mockups with the pre-installed Playwright Chromium.
// Usage: node tools/art/render.js <in.svg|in.html> <out.png> <width> <height> [scale] [bg]
// bg: "transparent" (default for SVG) or a CSS colour.
const { chromium } = require('playwright');
const path = require('path');
(async () => {
  const [inp, out, w, h, scale = '1', bg = 'transparent'] = process.argv.slice(2);
  const browser = await chromium.launch({ args: ['--allow-file-access-from-files', '--disable-web-security'] });
  const page = await browser.newPage({ viewport: { width: +w, height: +h }, deviceScaleFactor: +scale });
  const url = 'file://' + path.resolve(inp);
  if (inp.endsWith('.svg')) {
    const fs = require('fs'); const os = require('os');
    const tmp = path.join(os.tmpdir(), 'render_' + process.pid + '.html');
    fs.writeFileSync(tmp, `<html><body style="margin:0;background:${bg}"><img src="${url}" style="width:${w}px;height:${h}px;display:block"></body></html>`);
    await page.goto('file://' + tmp);
  } else {
    await page.goto(url);
  }
  await page.waitForLoadState('networkidle');
  await page.evaluate(() => document.fonts.ready);
  await page.screenshot({ path: out, omitBackground: bg === 'transparent' });
  await browser.close();
})();
