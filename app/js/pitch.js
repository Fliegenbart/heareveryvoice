/* Pitch of a singing voice (McLeod pitch method). Runs entirely on the device. */
const Pitch = (() => {
  function detect(x, rate) {
    const N = x.length, W = N >> 1, minT = Math.floor(rate / 1000), maxT = Math.min(W - 2, Math.floor(rate / 58));
    let rms = 0; for (let i = 0; i < N; i++) rms += x[i] * x[i]; rms = Math.sqrt(rms / N);
    if (rms < .004) return { midi: null, clarity: 0, rms };
    const nsdf = new Float32Array(maxT + 2);
    for (let t = 1; t <= maxT + 1; t++) {
      let ac = 0, m = 0;
      for (let i = 0; i < W; i++) { const a = x[i], b = x[i + t]; ac += a * b; m += a * a + b * b; }
      nsdf[t] = m ? 2 * ac / m : 0;
    }
    let t = 1; while (t < maxT && nsdf[t] > 0) t++;
    const peaks = []; let best = 0;
    for (; t <= maxT; t++) if (nsdf[t] > 0 && nsdf[t] > nsdf[t - 1] && nsdf[t] >= nsdf[t + 1]) { if (t >= minT) { peaks.push(t); best = Math.max(best, nsdf[t]); } }
    const p = peaks.find(k => nsdf[k] >= best * .9);
    if (!p || nsdf[p] < .8) return { midi: null, clarity: best, rms };
    const a = nsdf[p - 1], b = nsdf[p], c = nsdf[p + 1], d = (a - c) / (2 * (a - 2 * b + c)) || 0;
    return { midi: 69 + 12 * Math.log2(rate / (p + d) / 440), clarity: b, rms };
  }

  /* Distance to the target in semitones, any octave: -6 … +6 */
  const off = (midi, target) => { let d = (midi - target) % 12; if (d > 6) d -= 12; if (d < -6) d += 12; return d; };

  /* Judges a stream of readings. A note counts only once it is held steadily. */
  function judge(target, need = 11, wrongNeed = 20) {
    const w = [];
    return m => {
      if (m === null) { if (w.length) w.shift(); return { steady: 0 }; }
      w.push(m); if (w.length > wrongNeed) w.shift();
      const ref = w[w.length - 1]; let run = 0;
      for (let i = w.length - 1; i >= 0 && Math.abs(w[i] - ref) < .7; i--) run++;
      const s = w.slice(-run).sort((a, b) => a - b), mid = s[s.length >> 1], d = off(mid, target), hit = Math.abs(d) <= .5;
      if (hit && run >= need) return { steady: 1, done: true, ok: true, midi: mid, off: d };
      if (!hit && run >= wrongNeed) return { steady: 1, done: true, ok: false, midi: mid, off: d };
      return { steady: Math.min(1, run / need) };
    };
  }
  /* Scores a sung line. frames: [{t (ticks), midi | null}], voices: all lines, me: index of the sung line,
     tune: m => tuning offset. Only the settled middle of each note counts, so slides and breaths are forgiven. */
  function score(frames, voices, me, tune = () => 0) {
    const median = a => { const b = a.slice().sort((x, y) => x - y); return b[b.length >> 1]; };
    const notes = voices[me].filter(n => n.d >= 20), res = [], drift = {};
    for (const n of notes) {
      const a = n.s + Math.min(n.d * .35, 26), b = n.s + n.d * .95, f = frames.filter(x => x.t >= a && x.t <= b), sung = f.filter(x => x.midi !== null);
      if (f.length < 1 || sung.length < Math.max(1, f.length * .35)) { res.push({ n, state: 'silent' }); continue; }
      const goal = n.m + tune(n.m), d = median(sung.map(x => off(x.midi, goal)));
      if (Math.abs(d) <= .6) { res.push({ n, state: 'hit', off: d }); continue; }
      let to = null;
      voices.forEach((v, k) => { if (k === me || to !== null) return; const o = v.find(x => x.s <= (a + b) / 2 && x.s + x.d > (a + b) / 2); if (o && (o.m - n.m) % 12 && Math.abs(median(sung.map(x => off(x.midi, o.m + tune(o.m))))) <= .5) to = k; });
      if (to !== null) drift[to] = (drift[to] || 0) + 1;
      res.push({ n, state: 'miss', off: d, to });
    }
    const hits = res.filter(r => r.state === 'hit'), top = Object.entries(drift).sort((x, y) => y[1] - x[1])[0];
    return { res, hits: hits.length, total: res.length, silent: res.filter(r => r.state === 'silent').length, bias: hits.length ? median(hits.map(r => r.off)) : 0, drift: top && top[1] >= 2 ? +top[0] : null };
  }
  return { detect, off, judge, score };
})();
if (typeof module !== 'undefined') module.exports = Pitch;
