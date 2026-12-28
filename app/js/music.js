/* Repertoire and task generation. No DOM, no audio: this file runs in Node for testing.
   Time is in ticks: 48 ticks = one quarter note. Voices are ordered from highest to lowest.
   A note is {s: start, d: duration, m: MIDI pitch, p: diatonic step, C4 = 0}. m and p together give the exact spelling. */
const Music = (() => {
  const Q = 48;
  let pieces = [];
  const byId = {};

  const rnd = (a, b) => a + Math.floor(Math.random() * (b - a + 1));
  const pick = a => a[Math.floor(Math.random() * a.length)];
  const shuffle = a => { a = a.slice(); for (let i = a.length - 1; i > 0; i--) { const j = rnd(0, i); [a[i], a[j]] = [a[j], a[i]]; } return a; };
  const mod = (a, b) => ((a % b) + b) % b;

  /* ---------- Names and spelling ---------- */
  const LETTERS = 'CDEFGAB', NATURAL = [0, 2, 4, 5, 7, 9, 11];
  const alteration = n => n.m - (60 + 12 * Math.floor(n.p / 7) + NATURAL[mod(n.p, 7)]);
  const SIGN = { '-2': '♭♭', '-1': '♭', 0: '', 1: '♯', 2: '𝄪' };
  const noteName = n => LETTERS[mod(n.p, 7)] + (SIGN[alteration(n)] || '');
  const SHARPS = [3, 0, 4, 1, 5, 2, 6], FLATS = [6, 2, 5, 1, 4, 0, 3];      // steps C = 0 … B = 6
  const inKey = (step, fifths) => fifths > 0 && SHARPS.slice(0, fifths).includes(step) ? 1 : fifths < 0 && FLATS.slice(0, -fifths).includes(step) ? -1 : 0;

  const NAMES = {
    1: ['Voice'],
    2: ['Upper voice', 'Lower voice'],
    3: ['Upper voice', 'Middle voice', 'Lower voice'],
    4: ['Soprano', 'Alto', 'Tenor', 'Bass']
  };
  const the = name => 'the ' + name.toLowerCase();
  const cap = s => s[0].toUpperCase() + s.slice(1);
  const zone = (i, n) => i === 0 ? 'upper' : i === n - 1 ? 'lower' : 'inner';

  function init(data) {
    pieces = data.map(p => {
      const voices = p.voices.map(f => { const v = []; for (let i = 0; i < f.length; i += 4) v.push({ s: f[i], d: f[i + 1], m: f[i + 2], p: f[i + 3] }); return v; });
      return byId[p.id] = Object.assign({}, p, { voices });
    });
  }
  const bars = p => Math.ceil((p.end - p.up) / p.bar - .01);
  const barNo = (p, t) => Math.floor((t - p.up) / p.bar) + 1;
  function where(p, a, b) { const x = Math.max(1, barNo(p, a)), y = Math.max(x, barNo(p, b - 1)); return x === y ? `bar ${x}` : `bars ${x}–${y}`; }

  const from = (voice, t) => { let a = 0, b = voice.length; while (a < b) { const c = (a + b) >> 1; voice[c].s + voice[c].d > t ? b = c : a = c + 1; } return a; };      // first note still sounding after t
  const at = (voice, t) => { const n = voice[from(voice, t)]; return n && n.s <= t ? n : null; };
  /* A voice between a and b, relative to a. With a tail, the note struck on the final beat b rings on. */
  function cut(voice, a, b, tail) {
    const out = [];
    for (let i = from(voice, a); i < voice.length; i++) {
      const n = voice[i], e = n.s + n.d;
      if (n.s >= b) { if (tail && n.s === b) out.push({ ...n, s: b - a, d: tail }); break; }
      const s = Math.max(n.s, a), f = Math.min(e, tail && e > b ? b + tail : b);
      if (f - s >= 6) out.push({ ...n, s: s - a, d: f - s });
    }
    return out;
  }
  const lengthOf = vs => Math.max(0, ...vs.flatMap(v => v.map(n => n.s + n.d)));

  /* How clearly are the chosen voices separated in this window? */
  function quality(p, vs, a, b) {
    const act = vs.map(() => 0); let uni = 0, cross = 0, N = 0;
    for (let t = a; t < b; t += 12) {
      N++; let last = null, u = false, c = false;
      vs.forEach((v, i) => { const n = at(p.voices[v], t); if (!n) return; act[i]++; if (last !== null) { if (n.m === last) u = true; if (n.m > last) c = true; } last = n.m; });
      if (u) uni++; if (c) cross++;
    }
    return { act: act.map(x => x / N), uni: uni / N, cross: cross / N };
  }

  const hymn = p => p.group === 'Chorales & hymns';
  const hymns = () => pieces.filter(hymn);
  let recent = [];
  const used = p => { recent.push(p.id); if (recent.length > 5) recent.shift(); };
  /* Avoids recent pieces, but never gets stuck on the only fresh one */
  function pickPiece(pool) { const q = pool.filter(p => !recent.includes(p.id)); return pick(q.length > 1 && Math.random() < .85 ? q : pool); }
  /* Independent lines are easy to separate, hymns blend. So hymns arrive at the higher levels. */
  function pool(n, L) {
    const own = pieces.filter(p => p.voices.length === n);
    if (n === 4) return Math.random() < .5 ? own.filter(hymn) : own.filter(p => !hymn(p));
    return L < (n === 2 ? 4 : 7) || Math.random() < .5 ? own : hymns();
  }
  function subset(total, n) { const all = [...Array(total).keys()]; while (all.length > n) all.splice(rnd(0, all.length - 1), 1); return all; }

  function findWindow(n, L, o) {
    for (let k = 0; k < 1500; k++) {
      const p = pickPiece(o.pool || pool(n, L)), vs = o.vs ? o.vs(p) : subset(p.voices.length, n);
      const sec = 60 / (p.bpm * o.tempo) / Q, h = hymn(p), unit = p.bar * sec > o.max ? p.bar / 2 : p.bar;
      let len = unit; while ((len + unit) * sec <= o.max) len += unit;
      if (len * sec < o.min) continue;
      const a = (h ? 0 : p.up) + rnd(0, Math.max(0, Math.floor((p.end - len - p.bar) / unit))) * unit, b = a + len, tail = h ? 0 : 72;
      if (b + tail > p.end) continue;
      const q = quality(p, vs, a, b), relax = k > 1000 ? .12 : 0;
      if (Math.min(...q.act) < (o.active || .85) - relax || q.uni > (o.uni === undefined ? .06 : o.uni) + relax || q.cross > .08) continue;
      const voices = vs.map(v => cut(p.voices[v], a, b, tail));
      if (o.ok && !o.ok(voices, p)) continue;
      used(p); return { p, vs, a, b, voices };
    }
    return null;
  }

  /* ---------- Aids. They disappear step by step as the level rises ---------- */
  function aids(L) {
    return {
      boost: L <= 2 ? 9 : L === 3 ? 6 : L === 4 ? 4 : L === 5 ? 2 : 0,
      width: L <= 3 ? .8 : L <= 5 ? .5 : L <= 7 ? .25 : 0,
      sound: L <= 3 ? 'mixed' : L <= 5 ? 'strings' : L <= 7 ? 'piano' : pick(['piano', 'organ']),
      tempo: .74 + .032 * L
    };
  }
  const nVoices = L => L <= 3 ? 2 : L <= 7 ? 3 : 4;

  /* The singer's own part, mapped to textures with fewer voices */
  let mine = null;
  const setVoice = v => { mine = v; };
  const myPart = n => mine === null ? null : n === 4 ? mine : n === 3 ? [0, 1, 1, 2][mine] : n === 2 ? [0, 0, 1, 1][mine] : 0;
  function targetFor(n, L) {
    const own = myPart(n);
    if (own !== null && Math.random() < .6) return own;
    return L <= 2 ? pick([0, n - 1]) : n === 2 ? rnd(0, 1) : Math.random() < .55 ? rnd(1, n - 2) : pick([0, n - 1]);
  }

  function base(ex, L, w, o) {
    const h = aids(L), names = NAMES[w.voices.length];
    return Object.assign({
      ex, L, piece: w.p, title: w.p.title, sub: w.p.sub, comp: w.p.comp, where: where(w.p, w.a, w.b), fifths: w.p.fifths,
      bar: w.p.bar, up: w.p.up - w.a, voices: w.voices.map((notes, i) => ({ notes, name: names[i] })),
      bpm: w.p.bpm * h.tempo, boost: h.boost, width: h.width, sound: h.sound, target: null, pre: null
    }, o);
  }

  /* ---------- 1. Count ---------- */
  function count(L) {
    const opts = L < 3 ? [2, 3] : [2, 3, 4], n = pick(opts), h = aids(L);
    const w = findWindow(n, L, { pool: pieces.filter(p => L >= 5 ? p.voices.length === 4 : p.voices.length >= n), min: 3, max: L < 5 ? 7 : 5.5, tempo: h.tempo, active: .93, uni: .03 });
    return w && base('count', L, w, { boost: 0, prompt: 'How many voices are sounding?', options: opts.map(k => ({ label: `${k} voices` })), answer: opts.indexOf(n), explain: `There were ${['', '', 'two', 'three', 'four'][n]} voices.` });
  }

  /* ---------- 2. Moving voice ---------- */
  const CHORDS = [[0, 4, 7], [0, 3, 7], [0, 3, 6], [0, 4, 7, 10], [0, 3, 7, 10], [0, 4, 7, 11], [0, 3, 6, 10], [0, 3, 6, 9]].flatMap(c => [...Array(12).keys()].map(r => new Set(c.map(x => (x + r) % 12))));
  const isChord = ms => CHORDS.some(c => ms.every(m => c.has(m % 12)));
  function slice(n, o = {}) {
    for (let k = 0; k < 600; k++) {
      const p = pickPiece(hymns()), vs = o.vs || subset(4, n), t = p.up + rnd(0, Math.floor((p.end - p.up) / Q) - 2) * Q;
      const c = vs.map(v => at(p.voices[v], t)); if (c.some(x => !x) || c.some((x, i) => i && c[i - 1].m - x.m < 3)) continue;
      return { p, vs, t, c };
    }
  }
  function moving(L) {
    const n = L < 3 ? 2 : L < 6 ? 3 : 4;
    for (let k = 0; k < 3000; k++) {
      const { p, t, c } = slice(n), v = myPart(n) !== null && Math.random() < .4 ? myPart(n) : rnd(0, n - 1);
      if (n > 2 && !isChord(c.map(x => x.m))) continue;
      const step = (L < 4 ? 2 : 1) * pick([-1, 1]), local = p.voices.flat().filter(x => x.s < t + p.bar && x.s + x.d > t - p.bar);
      const model = local.find(x => mod(x.p, 7) === mod(c[v].p + step, 7)); if (!model) continue;      // keeps the new note in the key of the passage
      const np = c[v].p + step, z = { p: np, m: model.m + 12 * ((np - model.p) / 7) }, after = c.map((x, i) => i === v ? z.m : x.m);
      if (after.some((m, i) => i && after[i - 1] - m < 3) || (n > 2 && !isChord(after)) || (n === 2 && [1, 2, 6, 10, 11].includes(mod(after[0] - after[1], 12)))) continue;
      const again = L >= 5, voices = c.map((x, i) => i === v ? [{ s: 0, d: 80, m: x.m, p: x.p }, { s: 80, d: 112, ...z }] : again ? [{ s: 0, d: 80, m: x.m, p: x.p }, { s: 80, d: 112, m: x.m, p: x.p }] : [{ s: 0, d: 192, m: x.m, p: x.p }]);
      const nm = NAMES[n]; used(p);
      return base('moving', L, { p, voices, a: t, b: t + 1 }, { bar: 0, bpm: 62, boost: 0, target: v, prompt: 'Which voice moved?', options: nm.map(x => ({ label: x })), answer: v,
        explain: `${cap(the(nm[v]))} moved from ${noteName(c[v])} to ${noteName(z)}. Everything else stayed.`, source: `Chord from ${p.title}, ${p.comp}` });
    }
  }

  /* ---------- 3. Motion between two voices ---------- */
  let terms = false;
  const setTerms = v => { terms = v; };
  const MOTION = {
    contrary: { label: 'Contrary', hint: 'opposite directions', icon: 'contrary' }, same: { label: 'Same direction', hint: 'both up or both down', icon: 'same' },
    parallel: { label: 'Parallel', hint: 'same interval kept', icon: 'parallel' }, similar: { label: 'Similar', hint: 'same way, new interval', icon: 'similar' }, oblique: { label: 'Oblique', hint: 'one voice holds', icon: 'oblique' }
  };
  function classify(a, b) {
    const n = a.length - 1, u = b[0].m - a[0].m, l = b[n].m - a[n].m;
    if (!u && !l) return null; if (!u || !l) return 'oblique'; if (u * l < 0) return 'contrary';
    return a[0].p - a[n].p === b[0].p - b[n].p ? 'parallel' : 'similar';
  }
  function motion(L) {
    const n = L < 4 ? 2 : L < 7 ? 3 : 4, four = terms ? L >= 3 : L >= 7, kinds = four ? ['contrary', 'parallel', 'similar', 'oblique'] : ['contrary', 'same', 'oblique'], want = pick(kinds);
    for (let k = 0; k < 9000; k++) {
      const p = pickPiece(hymns()), vs = n === 4 ? [0, 1, 2, 3] : n === 3 ? [0, pick([1, 2]), 3] : pick([[0, 3], [0, 2], [1, 3], [0, 1]]), t = p.up + rnd(0, Math.floor((p.end - p.up) / Q) - 3) * Q;
      const a = vs.map(v => at(p.voices[v], t)), b = vs.map(v => at(p.voices[v], t + Q));
      if (a.concat(b).some(x => !x) || a.some((x, i) => i && a[i - 1].m <= x.m) || b.some((x, i) => i && b[i - 1].m <= x.m)) continue;
      const kind = classify(a, b); if (!kind || (four ? kind : kind === 'parallel' || kind === 'similar' ? 'same' : kind) !== want) continue;
      const u = b[0].m - a[0].m, l = b[n - 1].m - a[n - 1].m; if (Math.max(Math.abs(u), Math.abs(l)) > 7) continue;
      const nm = NAMES[n], voices = a.map((x, i) => [{ s: 0, d: 72, m: x.m, p: x.p }, { s: 72, d: 104, m: b[i].m, p: b[i].p }]);
      const step = (x, y) => x.m === y.m ? `held ${noteName(x)}` : `went ${y.m > x.m ? 'up' : 'down'} from ${noteName(x)} to ${noteName(y)}`;
      used(p);
      return base('motion', L, { p, voices, a: t, b: t + Q * 2 }, { bar: 0, bpm: 60, pair: [0, n - 1], prompt: n === 2 ? 'How do the two voices move?' : `How do ${the(nm[0])} and ${the(nm[n - 1])} move?`,
        options: kinds.map(x => MOTION[x]), answer: kinds.indexOf(want), explain: `${cap(the(nm[0]))} ${step(a[0], b[0])}, ${the(nm[n - 1])} ${step(a[n - 1], b[n - 1])}. That is ${kind} motion.` });
    }
  }

  /* ---------- 4. Follow one voice ---------- */
  function shape(notes, N = 40) {
    const len = lengthOf([notes]), r = []; let j = 0;
    for (let i = 0; i < N; i++) { const t = (i + .5) / N * len; while (j < notes.length - 1 && notes[j + 1].s <= t) j++; r.push(notes[j].m); }
    const mean = r.reduce((x, y) => x + y) / N, sd = Math.sqrt(r.reduce((x, y) => x + (y - mean) ** 2, 0) / N) || 1;
    return r.map(x => (x - mean) / sd);
  }
  const shapeDiff = (a, b) => { const x = shape(a), y = shape(b); return Math.sqrt(x.reduce((s, v, i) => s + (v - y[i]) ** 2, 0) / x.length); };
  const range = v => Math.max(...v.map(n => n.m)) - Math.min(...v.map(n => n.m));

  function follow(L) {
    const n = nVoices(L), h = aids(L), t = targetFor(n, L);
    const w = findWindow(n, L, { min: 3.2, max: L < 5 ? 5.5 : 7.5, tempo: h.tempo, ok: v => v[t].length >= 4 && v[t].length <= (L < 4 ? 14 : 22) && range(v[t]) >= 4 && v[t][0].s === 0 });
    if (!w) return null;
    const line = w.voices[t], hi = Math.max(...line.map(x => x.m)), lo = Math.min(...line.map(x => x.m)), len = lengthOf([line]), flip = v => v.map(x => ({ ...x, m: hi + lo - x.m }));
    const back = line.map(x => ({ ...x, s: len - x.s - x.d })).reverse(), cand = [flip(line), back, flip(back), ...w.voices.filter((v, i) => i !== t && v.length > 2 && range(v) > 2)];
    for (let k = 0; k < 14; k++) { const a = w.p.up + rnd(0, Math.max(0, bars(w.p) - 3)) * w.p.bar, c = cut(w.p.voices[w.vs[t]], a, a + (w.b - w.a), 0); if (c.length > 3 && c[0].s === 0 && range(c) > 2) cand.push(c); }
    const need = L < 4 ? 1.1 : L < 7 ? .85 : .6, total = L < 6 ? 3 : 4, chosen = [];
    for (const lim of [need, .5, .3]) for (const c of shuffle(cand)) { if (chosen.length >= total - 1) break; if (!chosen.includes(c) && shapeDiff(c, line) > lim && chosen.every(x => shapeDiff(x, c) > lim * .6)) chosen.push(c); }
    if (chosen.length < total - 1) return null;
    const opts = shuffle([line, ...chosen]), name = NAMES[n][t];
    return base('follow', L, w, { target: t, pre: 'note', prompt: `Which shape did ${the(name)} take?`, options: opts.map(c => ({ contour: c })), answer: opts.indexOf(line), explain: `This is the line of ${the(name)}.` });
  }

  /* ---------- 5. Pick out the melody ---------- */
  function vary(line, k, L) {
    const local = [...new Map(line.map(x => [mod(x.p, 7), x])).values()], out = line.map(x => ({ ...x }));
    const idx = shuffle([...Array(line.length).keys()].filter(i => i > 0 && line[i].d >= 10)).slice(0, k);
    for (const i of idx) {
      const c = [];
      for (const st of L < 6 ? [-3, -2, 2, 3] : [-2, -1, 1, 2]) { const np = line[i].p + st, mdl = local.find(x => mod(x.p, 7) === mod(np, 7)); if (mdl) { const m = mdl.m + 12 * ((np - mdl.p) / 7); if (m !== out[i - 1].m && Math.abs(m - out[i - 1].m) <= 12) c.push({ p: np, m }); } }
      if (c.length) Object.assign(out[i], pick(c));
    }
    return out;
  }
  function extract(L) {
    const n = nVoices(L), h = aids(L), t = targetFor(n, L);
    const w = findWindow(n, L, { min: 2.8, max: L < 5 ? 4.6 : 6, tempo: h.tempo, ok: v => v[t].length >= 4 && v[t].length <= (L < 5 ? 13 : 20) && v[t][0].s === 0 && range(v[t]) >= 3 });
    if (!w) return null;
    const line = w.voices[t], ds = [], key = v => v.map(x => x.s + ':' + x.m).join(), k = L < 4 ? 4 : L < 6 ? 3 : L < 8 ? 2 : 1;
    if (L < 4) ds.push(pick(w.voices.filter((_, i) => i !== t)));
    for (let g = 0; g < 200 && ds.length < 2; g++) { const v = vary(line, Math.min(k, line.length - 1), L); if ([line, ...ds].every(x => key(x) !== key(v))) ds.push(v); }
    if (ds.length < 2) return null;
    const opts = shuffle([line, ...ds]), name = NAMES[n][t];
    return base('extract', L, w, { target: t, pre: 'note', prompt: `Which melody did ${the(name)} have?`, options: opts.map(v => ({ melody: v })), answer: opts.indexOf(line), explain: `Melody ${opts.indexOf(line) + 1} was ${the(name)}.` });
  }

  /* ---------- 6. Find the subject ---------- */
  function subject(L) {
    const n = nVoices(L), src = pieces.filter(p => p.theme && p.voices.length === n);
    for (let k = 0; k < 2500; k++) {
      const p = pickPiece(src), th = p.theme, hit = pick(th.hits); if (hit[1] === th.s && hit[0] === th.v) continue;
      const half = p.bar / 2, a = p.up + Math.floor((hit[1] - p.up) / half) * half, b = p.up + Math.ceil((hit[2] - p.up) / half) * half; if (a < 0 || b > p.end) continue;
      const vs = p.voices.map((_, i) => i), q = quality(p, vs, a, b);
      if (q.act.some((x, i) => x < (i === hit[0] ? .7 : n === 4 ? .3 : .5)) || q.cross > .15) continue;
      if (th.loose.some(x => x[0] !== hit[0] && x[1] > a - p.bar && x[1] < b - Q / 2)) continue;
      const word = p.group === 'Fugues' ? 'subject' : 'theme', voices = vs.map(v => cut(p.voices[v], a, b, 72));
      const mean = voices.map(v => v.reduce((x, y) => x + y.m * y.d, 0) / v.reduce((x, y) => x + y.d, 0)); if (mean.some((x, i) => i && mean[i - 1] <= x)) continue;
      used(p);
      return base('subject', L, { p, vs, a, b, voices }, { boost: 0, word, target: hit[0], theme: cut(p.voices[th.v], th.s, th.e, 0), pre: 'theme', prompt: `Which voice has the ${word}?`,
        options: NAMES[n].map(x => ({ label: x })), answer: hit[0], explain: `The ${word} was in ${the(NAMES[n][hit[0]])}.` });
    }
  }

  /* ---------- 7. One note out of a chord ---------- */
  function note(L) {
    const n = L < 2 ? 1 : L < 5 ? 2 : L < 8 ? 3 : 4, own = myPart(n);
    for (let k = 0; k < 900; k++) {
      const { p, t, c } = slice(n); if (new Set(c.map(x => x.m % 12)).size < n) continue;      // a doubled note would make the answer ambiguous
      const v = n === 1 ? 0 : own !== null && Math.random() < .6 ? own : n === 2 ? rnd(0, 1) : rnd(1, n - 2), name = NAMES[n][v]; used(p);
      return base('note', L, { p, voices: c.map(x => [{ s: 0, d: 144, m: x.m, p: x.p }]), a: t, b: t + 1 }, { bar: 0, bpm: 60, target: v, goal: { m: c[v].m, p: c[v].p },
        prompt: n === 1 ? 'Find this note' : `Find ${the(name)}’s note`, options: [], answer: 0, explain: `The note was ${noteName(c[v])}.`, source: `Chord from ${p.title}, ${p.comp}` });
    }
  }

  /* ---------- 8. Hold your part ---------- */
  function part(L) {
    const n = L < 3 ? 2 : L < 6 ? 3 : 4, me = mine === null ? pick([0, 1, 2, 3]) : mine, h = aids(L);
    const src = L < 7 || Math.random() < .6 ? hymns() : pieces.filter(p => p.group === 'Choral' && p.id !== 'oyseaux');
    const w = findWindow(n, L, { pool: src, min: 4.5, max: L < 5 ? 7 : 10, tempo: Math.min(.95, h.tempo), uni: .15,
      vs: () => n === 4 ? [0, 1, 2, 3] : [me, ...shuffle([0, 1, 2, 3].filter(x => x !== me)).slice(0, n - 1)].sort(),
      ok: (v, p) => v.every(x => x.length > 1 && x[0].s === 0) && lengthOf(v) > 0 });
    if (!w) return null;
    const t = w.vs.indexOf(me), names = w.vs.map(v => NAMES[4][v]), q = base('part', L, w, {});
    q.voices.forEach((v, i) => { v.name = names[i]; });
    return Object.assign(q, { target: t, part: true, show: L < 7, guide: L <= 1 ? .45 : L === 2 ? .3 : L === 3 ? .16 : 0, bpm: w.p.bpm * Math.min(.95, h.tempo), boost: 0,
      prompt: `Sing the ${names[t].toLowerCase()} part while the others sing theirs`, options: [], answer: 0, explain: '' });
  }

  const GEN = { count, moving, motion, follow, extract, subject, note, part };
  function make(ex, level) {
    const L = Math.max(1, Math.min(10, Math.floor(level)));
    for (let i = 0; i < 40; i++) { const q = GEN[ex](L); if (q) return q; }
    throw new Error(`No task found: ${ex} ${L}`);
  }

  return { Q, init, make, cut, at, lengthOf, noteName, alteration, inKey, classify, isChord, NAMES, the, cap, zone, bars, barNo, setVoice, setTerms, myPart, byId, get pieces() { return pieces; } };
})();
if (typeof module !== 'undefined') module.exports = Music;
