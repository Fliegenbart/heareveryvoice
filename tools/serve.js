/* Serves app/ locally: node tools/serve.js [port] */
const http = require('http'), fs = require('fs'), path = require('path');
const ROOT = path.join(__dirname, '..', 'app');
const TYPE = { html: 'text/html; charset=utf-8', js: 'text/javascript; charset=utf-8', json: 'application/json', mp3: 'audio/mpeg', woff2: 'font/woff2' };
const serve = port => new Promise((ok, no) => {
  const s = http.createServer((q, r) => {
    let p; try { p = decodeURIComponent(q.url.split('?')[0]); } catch (e) { r.writeHead(400).end(); return; }
    const f = path.join(ROOT, p.endsWith('/') ? p + 'index.html' : p);
    if (!f.startsWith(ROOT + path.sep)) { r.writeHead(403).end(); return; }
    fs.readFile(f, (e, d) => { if (e) { r.writeHead(404).end(); return; } r.writeHead(200, { 'content-type': TYPE[path.extname(f).slice(1)] || 'application/octet-stream', 'cache-control': 'no-store' }); r.end(d); });
  });
  s.on('error', no); s.listen(port, '127.0.0.1', () => ok(s));
});
module.exports = serve;
if (require.main === module) { const port = +process.argv[2] || 8080; serve(port).then(() => console.log(`Hear Every Voice: http://localhost:${port}`), e => { console.error(e.message); process.exit(1); }); }
