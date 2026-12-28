/* Walks each kind of user through every exercise at three levels, then through every piece in the Listening Room. */
const { open, sleep, check, run } = require('./lib');
run(async () => {
  for (const who of ['choir', 'organ', 'student', 'listener']) {
    const phone = who === 'choir' || who === 'listener', { pg, errs, shot, close } = await open(phone ? { w: 375, h: 780, d: 2, dark: who === 'listener' } : {}), bad = [];
    await shot(who + '-home'); await pg.click('#go'); await sleep(150); await pg.click(`[data-w=${who}]`); await sleep(150); if (who === 'choir') await pg.click('[data-p="2"]'); await sleep(300); await pg.click('#quit'); await sleep(100);
    await pg.evaluate(() => { const m = Music.make; Music.make = e => window.__q = m(e, window.__L); });
    for (const k of ['count', 'moving', 'motion', 'follow', 'extract', 'subject', 'note', 'part']) for (const L of [1, 6, 10]) {
      await pg.evaluate(l => { window.__L = l; document.querySelector('nav a').click(); }, L); await sleep(120); await pg.click(`[data-k=${k}]`); await sleep(150);
      if (k === 'part') { await shot(`${who}-part-${L}`); await pg.click('#quit'); continue; }
      if (k === 'note') {
        if (await pg.$('#toKeys')) { await pg.click('#toKeys'); await sleep(80); }
        await pg.evaluate(() => [...document.querySelectorAll('#keys button')].find(x => x.dataset.n % 12 === __q.goal.m % 12).click()); await sleep(80); await pg.click('#check');
      } else await pg.evaluate(() => document.querySelectorAll('#opt [data-a]')[__q.answer].click());
      await sleep(150); const r = await pg.evaluate(() => [document.querySelector('#vT').textContent, document.querySelector('#vE').textContent, document.documentElement.scrollWidth - innerWidth, document.body.innerText.match(/undefined|NaN|null/)]);
      if (r[0] !== 'Correct' || !r[1] || r[2] > 0 || r[3]) bad.push([k, L, r]); if (L === 10) await shot(`${who}-${k}`); await pg.click('#quit');
    }
    check(who + ': every exercise', !bad.length, bad);
    await pg.evaluate(() => { location.hash = '#listening-room'; }); await sleep(300); const ids = await pg.$$eval('#piece option', o => o.map(x => x.value)), odd = [];
    for (const id of ids) { await pg.select('#piece', id); const o = await pg.evaluate(() => [document.documentElement.scrollWidth - innerWidth, document.querySelector('#rS').textContent]); if (o[0] > 0 || /undefined|NaN/.test(o[1])) odd.push([id, o]); }
    check(`${who}: ${ids.length} pieces`, ids.length > 0 && !odd.length, odd); await shot(who + '-room');
    check(who + ': no page errors', !errs.length, errs); await close();
  }
});
