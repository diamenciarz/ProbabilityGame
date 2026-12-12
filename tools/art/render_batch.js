// Rasterises many SVG files in one browser session.
// Usage: node tools/art/render_batch.js jobs.json   (jobs: [{in, out, w, h}])
const { chromium } = require('playwright');
const fs = require('fs'); const path = require('path'); const os = require('os');
(async () => {
  const jobs = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
  const browser = await chromium.launch({ args: ['--allow-file-access-from-files'] });
  const page = await browser.newPage({ viewport: { width: 64, height: 64 } });
  const tmp = path.join(os.tmpdir(), 'render_batch_' + process.pid + '.html');
  for (const j of jobs) {
    fs.mkdirSync(path.dirname(j.out), { recursive: true });
    await page.setViewportSize({ width: j.w, height: j.h });
    fs.writeFileSync(tmp, `<html><body style="margin:0;background:transparent"><img src="file://${path.resolve(j.in)}" style="width:${j.w}px;height:${j.h}px;display:block"></body></html>`);
    await page.goto('file://' + tmp);
    await page.waitForLoadState('networkidle');
    await page.screenshot({ path: j.out, omitBackground: true });
  }
  await browser.close();
  console.log(`${jobs.length} files rendered`);
})();
