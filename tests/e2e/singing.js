/* A synthetic singer: follows the right line, sings 25 cents flat, follows another voice, or stays silent. */
const { open, sleep, check, run } = require('./lib');
run(async () => {
  const { pg, errs, close } = await open();
  await pg.evaluate(() => {
    const mk = Music.make, pl = Sound.play; let dest; Music.make = (e, l) => window.__q = mk(e, window.__L || l);
    navigator.mediaDevices.getUserMedia = async () => { dest = Sound.context().createMediaStreamDestination(); return dest.stream; };
    Sound.play = o => {
      const h = pl(o); if (!dest || window.__who === 'none' || !o.voices.some(v => v.inst === 'click')) return h;
      const c = Sound.context(), q = window.__q, k = window.__who === 'other' ? (q.target + 1) % q.voices.length : q.target, spt = 60 / q.bpm / 48, t0 = c.currentTime + .09 + 192 * spt, os = c.createOscillator(), g = c.createGain();
      os.type = 'sawtooth'; g.gain.value = 0; os.connect(g).connect(dest);
      for (const n of q.voices[k].notes) { os.frequency.setValueAtTime(440 * 2 ** ((n.m - 69 + window.__off) / 12), t0 + n.s * spt); g.gain.setValueAtTime(.2, t0 + n.s * spt); g.gain.setValueAtTime(0, t0 + (n.s + n.d * .93) * spt); }
      os.start(); os.stop(t0 + 40); return h;
    };
  });
  await pg.click('[data-k=part]'); await sleep(400);
  for (const [who, L, off] of [['me', 1, 0], ['me', 5, -.25], ['other', 4, 0], ['me', 9, 0], ['none', 5, 0]]) {
    await pg.evaluate((w, l, o) => { window.__who = w; window.__L = l; window.__off = o; }, who, L, off);
    if (await pg.$eval('#verdict', e => !e.hidden)) await pg.click('#next'); else { await pg.click('#quit'); await sleep(100); await pg.click('nav a'); await sleep(100); await pg.click('[data-k=part]'); } await sleep(400);
    const d = await pg.evaluate(() => (Music.lengthOf(window.__q.voices.map(v => v.notes)) / 48 + 4) * 60 / window.__q.bpm); await pg.click('#singP'); await sleep(d * 1000 + 1500);
    const r = await pg.evaluate(() => ({ done: !document.querySelector('#verdict').hidden, title: document.querySelector('#vT').textContent, text: document.querySelector('#vE').textContent, note: document.querySelector('#singT') && document.querySelector('#singT').textContent }));
    check(`${who}, level ${L}, ${off * 100} cents`, who === 'none' ? !r.done && /too little/.test(r.note) : r.done && r.title === (who === 'me' ? 'Correct' : 'Not quite') && (!off || /25 cents flat|2\d cents flat/.test(r.text)), r);
  }
  check('no page errors', !errs.length, errs); await close();
});
