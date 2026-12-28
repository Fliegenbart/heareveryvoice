/* Saved progress: data from earlier versions, account sync (stubbed), settings, reset, keyboard; and tuning of every instrument. */
const { open, sleep, check, run } = require('./lib');
const V3 = { v: 3, epoch: 5, ex: { verlauf: { r: 4.2, n: 20, ok: 15, cal: false, hist: [2, 3, 4.2], last: 1 } }, pos: { mittel: [3, 9] }, tage: { '2026-12-27': 9 }, set: { klang: 'orgel', laut: 60, laenge: 20 } };
const V4 = { v: 4, epoch: 0, ex: { motion: { r: 3.5, n: 9, ok: 6, cal: false, hist: [3.5], last: 1 } }, zones: {}, days: {}, set: {} };
const pre = (key, data) => `(() => { if (location.protocol === 'about:' || localStorage.__i) return; localStorage.__i = 1; localStorage['${key}'] = ${JSON.stringify(JSON.stringify(data))}; })();`;
const cloud = `(() => { if (location.protocol === 'about:') return; const g = () => JSON.parse(localStorage.__c || 'null'); const doc = { get: async () => ({ exists: !!g(), data: g, metadata: { fromCache: false } }), set: async d => { localStorage.__c = JSON.stringify(d); } };
  window.claude = { use: async n => n === 'db' ? { doc: () => doc } : n === 'user' ? { id: async () => 'u1' } : null }; })();`;
const saved = pg => pg.evaluate(() => JSON.parse(localStorage['heareveryvoice.v4'] || 'null'));
run(async () => {
  let s = await open({ pre: pre('polyphon.v4', V4) }); await sleep(300);
  check('keeps progress saved as Polyphon v4', /Hear contrary motion[\s\S]*?Level 3\.5/.test(await s.pg.$eval('#exList', e => e.innerText))); await s.close();

  s = await open({ pre: pre('polyphon.v3', V3) + cloud }); const { pg, errs } = s; await sleep(600);
  check('keeps progress from version 3', /Follow one voice[\s\S]*?Level 4\.2/.test(await pg.$eval('#exList', e => e.innerText)));
  await pg.click('[data-k=moving]'); await sleep(400); await pg.keyboard.press('1'); await sleep(3200);
  const c = await pg.evaluate(() => JSON.parse(JSON.parse(localStorage.__c).state)); check('syncs to the account', c.ex.moving.n === 1 && c.ex.follow.r === 4.2, c.ex);
  await pg.keyboard.press('Space'); await sleep(300); check('Space goes to the next task', await pg.$$eval('#dots i', a => a.findIndex(x => x.className === 'c')) === 1); await pg.keyboard.press('Escape'); await sleep(200);
  await pg.click('#openSet'); await pg.click('#wWho [data-v=\'"organ"\']'); await pg.click('#wPitch [data-v="415"]'); await pg.select('#temper', 'meantone'); const o = (await saved(pg)).set;
  check('settings are saved', o.who === 'organ' && o.a4 === 415 && o.temper === 'meantone' && o.sound === 'organ' && o.len === 20, o);
  await pg.click('#reset'); await pg.click('#reset'); await sleep(200); check('reset clears progress, also the old keys', !Object.keys((await saved(pg)).ex).length && await pg.evaluate(() => !localStorage['polyphon.v3']));
  await pg.reload({ waitUntil: 'networkidle2' }); await sleep(500); check('progress stays cleared after a reload', !/Level \d/.test(await pg.$eval('#exList', e => e.innerText))); check('no page errors', !errs.length, errs); await s.close();

  s = await open(); await s.pg.click('#heroPlay'); await sleep(300);
  const t = await s.pg.evaluate(async () => {
    const nap = ms => new Promise(r => setTimeout(r, ms)), x = new Float32Array(2048), out = {}; Sound.stop(); await Sound.load(['piano', 'organ', 'strings', 'winds', 'mixed'], 4);
    for (const [i, l, h] of [['piano', 36, 80], ['organ', 40, 80], ['violin', 55, 81], ['viola', 48, 79], ['cello', 36, 72], ['flute', 60, 81], ['oboe', 58, 81], ['clarinet', 50, 81], ['bassoon', 43, 72]]) {
      out[i] = 0; for (let n = l; n <= h; n += 6) { Sound.play({ voices: [{ notes: [{ s: 0, d: 70, m: n }], inst: i, gain: 1 }], bpm: 60 }); await nap(560); const a = []; for (let k = 0; k < 5; k++) { Sound.wave(x); const d = Pitch.detect(x, Sound.context().sampleRate); if (d.midi !== null) a.push(d.midi); await nap(45); } a.sort((p, q) => p - q); out[i] = Math.max(out[i], a.length ? Math.abs(a[a.length >> 1] - n) : 9); }
    } return out;
  });
  check('every instrument is within 12 cents', Object.values(t).every(v => v < .12), t); await s.close();
});
