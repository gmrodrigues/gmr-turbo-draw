const { chromium } = require('playwright');
(async () => {
  const browser = await chromium.launch({headless: true, args: ['--no-sandbox', '--enable-webgl', '--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader']});
  const page = await browser.newPage({viewport: {width: 1280, height: 800}});
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  page.on('console', message => {
    const value = message.text();
    console.log(value);
    if (/SCRIPT ERROR:|Parse Error:|Failed to load script|Compilation failed/.test(value)) errors.push(value);
  });
  const response = await page.goto(process.env.TURBO_DRAW_WEB_URL || 'http://127.0.0.1:8765/', {waitUntil: 'networkidle'});
  if (!response.ok()) throw new Error(`HTTP ${response.status()}`);
  await page.waitForFunction(() => {
    const overlay = document.getElementById('status');
    if (!overlay) return !!document.getElementById('canvas');
    const style = getComputedStyle(overlay);
    return style.display === 'none' || style.visibility === 'hidden';
  }, null, {timeout: 90000});
  await page.waitForTimeout(2000);
  await page.screenshot({path: '.local/web-startup.png'});
  if (errors.length) throw new Error(errors.join('\n'));
  console.log('WEB_RUNTIME_VALIDATED: startup, WebAssembly, WebGL, no script errors');
  await browser.close();
})().catch(error => { console.error(error); process.exit(1); });
