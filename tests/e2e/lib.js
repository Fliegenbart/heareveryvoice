/* Opens the app in a real Chrome. Set CHROME_PATH if Chrome is not in a usual place. */
const fs = require('fs'), path = require('path'), puppeteer = require('puppeteer-core'), serve = require('../../tools/serve');
const chrome = [process.env.CHROME_PATH, '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', '/usr/bin/google-chrome', '/usr/bin/chromium', 'C:/Program Files/Google/Chrome/Application/chrome.exe'].find(p => p && fs.existsSync(p));
const SHOTS = path.join(__dirname, 'shots'); fs.mkdirSync(SHOTS, { recursive: true });
const sleep = ms => new Promise(r => setTimeout(r, ms));
let failed = 0;
const check = (name, ok, info) => { console.log(ok ? 'ok   ' : 'FAIL ', name, ok ? '' : JSON.stringify(info)); if (!ok) failed++; };
/* o: {w, h, d, dark, pre: script that runs before the page} */
async function open(o = {}) {
  if (!chrome) throw new Error('Chrome not found. Set CHROME_PATH.');
  const server = await serve(0), b = await puppeteer.launch({ executablePath: chrome, args: ['--no-sandbox', '--autoplay-policy=no-user-gesture-required', '--use-fake-ui-for-media-stream', '--use-fake-device-for-media-stream'] }), pg = await b.newPage(), errs = [];
  await pg.setViewport({ width: o.w || 1000, height: o.h || 900, deviceScaleFactor: o.d || 1 });
  if (o.dark) await pg.emulateMediaFeatures([{ name: 'prefers-color-scheme', value: 'dark' }]);
  pg.on('pageerror', e => errs.push(e.message)); pg.on('console', m => { if (m.type() === 'error') errs.push(m.text()); }); pg.on('requestfailed', r => errs.push('request ' + r.url()));
  if (o.pre) await pg.evaluateOnNewDocument(o.pre);
  await pg.goto(`http://127.0.0.1:${server.address().port}/`, { waitUntil: 'networkidle2' });
  return { pg, errs, shot: n => pg.screenshot({ path: path.join(SHOTS, n + '.png') }), close: async () => { await b.close(); server.close(); } };
}
const run = f => f().then(() => { console.log(failed ? `${failed} failed` : 'all passed'); process.exit(failed ? 1 : 0); }, e => { console.error('FAIL', e); process.exit(1); });
module.exports = { open, sleep, check, run };
