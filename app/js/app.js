/* Screens, sessions and learning record. Uses Music, Sound, Pitch and Staff. */
{
const $ = id => document.getElementById(id);
const esc = s => String(s).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const one = x => x.toFixed(1), many = (n, w) => `${n} ${w}${n === 1 ? '' : 's'}`, wait = ms => new Promise(r => setTimeout(r, ms));
const PLAY = '<svg class="i f" viewBox="0 0 20 20"><path d="M5 2.5v15l13-7.5z"/></svg>', STOP = '<svg class="i f" viewBox="0 0 20 20"><path d="M4 3h4.5v14H4zM11.5 3H16v14h-4.5z"/></svg>';
const YES = '<svg class="i m" viewBox="0 0 20 20"><path d="M3.5 10.5l4.5 4.5 8.5-10"/></svg>', NO = '<svg class="i m" viewBox="0 0 20 20"><path d="M4.5 4.5l11 11M15.5 4.5l-11 11"/></svg>', MORE = '<svg class="i" viewBox="0 0 20 20"><path d="M7 3.5l6.5 6.5L7 16.5"/></svg>';
const MIC = '<svg class="i" viewBox="0 0 20 20"><rect x="7" y="2" width="6" height="10" rx="3"/><path d="M4 9.5a6 6 0 0012 0M10 15.5V18"/></svg>';

const SKILLS = [
  { k: 'count', name: 'Count the voices', text: 'How many are sounding at once?' },
  { k: 'moving', name: 'Spot the moving voice', text: 'One note of a chord changes. Which voice was it?' },
  { k: 'motion', name: 'Hear contrary motion', text: 'Do two voices move in opposite directions?' },
  { k: 'follow', name: 'Follow one voice', text: 'Track a line through the texture and find its shape.' },
  { k: 'extract', name: 'Pick out the melody', text: 'Which melody was inside the music?' },
  { k: 'subject', name: 'Find the subject', text: 'Which voice enters with the fugue subject?' },
  { k: 'note', name: 'Find a note in a chord', text: 'Pull out one note. Play it or sing it.' },
  { k: 'part', name: 'Hold your part', text: 'Sing your line while the others sing theirs.' }
];
const NAME = Object.fromEntries(SKILLS.map(u => [u.k, u.name]));
const WHO = { choir: ['Choir singer', 'Hold your part and find your note'], organ: ['Organist or pianist', 'Independent lines, organ sound'], student: ['Music student', 'Counterpoint with exam terms'], listener: ['Curious listener', 'Hear more in the music you love'] };

/* ================= Learning record ================= */
const KEY = 'heareveryvoice.v4', OLD = ['polyphon.v4', 'polyphon.v3', 'polyphon.v2'];      // the app was called Polyphon until December 2026
const fresh = () => ({ v: 4, epoch: 0, ex: {}, zones: { upper: [0, 0], inner: [0, 0], lower: [0, 0] }, days: {}, set: { who: null, voice: null, sound: 'level', vol: 80, len: 12, answer: 'keys', part: false, terms: false, a4: 440, temper: 'equal', room: null } });
const today = (d = new Date()) => `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
/* Records from earlier versions keep their levels and days */
function upgrade(o) {
  if (!o || typeof o !== 'object') return null; const n = fresh();
  if (o.v === 4) return { ...n, ...o, zones: { ...n.zones, ...o.zones }, set: { ...n.set, ...o.set } };
  if (o.v === 3) {
    const E = { zaehlen: 'count', bewegung: 'moving', verhaeltnis: 'motion', verlauf: 'follow', herausloesen: 'extract', thema: 'subject', singen: 'note' }, Z = { ober: 'upper', mittel: 'inner', unter: 'lower' }, K = { stufe: 'level', klavier: 'piano', streicher: 'strings', blaeser: 'winds', orgel: 'organ' };
    for (const k in o.ex || {}) if (E[k]) n.ex[E[k]] = o.ex[k]; for (const k in o.pos || {}) if (Z[k]) n.zones[Z[k]] = o.pos[k];
    n.days = o.tage || {}; n.epoch = o.epoch || 0; if (o.set) { n.set.sound = K[o.set.klang] || 'level'; n.set.vol = o.set.laut === undefined ? 80 : o.set.laut; n.set.len = o.set.laenge || 12; } return n;
  }
  if (o.history) { n.days = { ...o.history }; return n; }
  return null;
}
function read() { for (const k of [KEY, ...OLD]) { try { const r = upgrade(JSON.parse(localStorage.getItem(k))); if (r) return r; } catch (e) { /* storage may be blocked */ } } return fresh(); }
let S = read();
const E = k => S.ex[k] || (S.ex[k] = { r: 1, n: 0, ok: 0, cal: true, hist: [], last: 0 });
let cloud = null, cT = 0, busy = false, dirty = false;
const store = () => { try { localStorage.setItem(KEY, JSON.stringify(S)); } catch (e) { /* private mode */ } };
function save() { store(); if (cloud) { clearTimeout(cT); cT = setTimeout(push, 2500); } }
async function push() {
  if (!cloud) return; if (busy) { dirty = true; return; } busy = true;
  try { await cloud.set({ state: JSON.stringify({ ...S, set: undefined }) }); $('syncT').textContent = 'Saved to your account and in sync on all your devices.'; } catch (e) { $('syncT').textContent = 'Saved in this browser. Syncing with your account is not working right now.'; }
  busy = false; if (dirty) { dirty = false; push(); }
}
function merge(a, b) {                        // a = this device, b = account
  if ((b.epoch || 0) !== (a.epoch || 0)) return { ...((b.epoch || 0) > (a.epoch || 0) ? b : a), set: a.set };
  const r = { ...a, ex: { ...a.ex }, days: { ...a.days }, zones: { ...a.zones } };
  for (const k in b.ex) if (!r.ex[k] || b.ex[k].n > r.ex[k].n) r.ex[k] = b.ex[k];
  for (const t in b.days) r.days[t] = Math.max(r.days[t] || 0, b.days[t]);
  for (const z in b.zones) if (!r.zones[z] || b.zones[z][1] > r.zones[z][1]) r.zones[z] = b.zones[z];
  return r;
}
async function connect() {
  if (!window.claude || !claude.use) return;
  const [db, user] = await Promise.all([claude.use('db'), claude.use('user')]); if (!db || !user) return;
  const id = await user.id(); if (!id) return;
  const ref = db.doc(`data/users/${id}/stand`), snap = await ref.get();
  if (!snap.exists && snap.metadata && snap.metadata.fromCache) return;        // unknown, so overwrite nothing
  if (snap.exists) { const d = snap.data(), b = upgrade(JSON.parse(d.state || d.stand)); if (b) { S = merge(S, b); store(); if (!session) show(view); } }
  cloud = ref; push();
}
function record(q, ok, plays) {
  const e = E(q.ex); e.n++; if (ok) e.ok++;
  if (ok) e.r += e.cal ? 1 : plays <= 1 ? .3 : plays === 2 ? .22 : .15; else { e.r -= e.cal ? .5 : .7; e.cal = false; }
  if (e.r >= 8) e.cal = false;
  e.r = Math.max(1, Math.min(10, Math.round(e.r * 100) / 100)); e.last = Date.now(); e.hist.push(e.r); if (e.hist.length > 80) e.hist = e.hist.slice(-80);
  if (zoned(q)) { const z = S.zones[zoneOf(q)]; z[1]++; if (ok) z[0]++; }
  const t = today(); S.days[t] = (S.days[t] || 0) + 1; save();
}
const zoned = q => q.target !== null && q.voices.length > 1 && q.ex !== 'subject';
const zoneOf = q => { const n = q.voices[q.target].name; return q.part ? { Soprano: 'upper', Bass: 'lower' }[n] || 'inner' : Music.zone(q.target, q.voices.length); };
function streak() { const d = new Date(); let n = 0; if (!S.days[today(d)]) d.setDate(d.getDate() - 1); while (S.days[today(d)]) { n++; d.setDate(d.getDate() - 1); } return n; }
const total = () => SKILLS.reduce((s, u) => s + (S.ex[u.k] ? S.ex[u.k].n : 0), 0);
function apply() { Music.setVoice(S.set.voice); Music.setTerms(S.set.terms); Sound.setTuning(S.set.a4, S.set.temper); Sound.setVolume((S.set.vol / 100) ** 1.5 * 2.2); }

/* ================= Shared pieces ================= */
const heroRoll = new Staff($('heroRoll')), roll = new Staff($('roll')), roomRoll = new Staff($('roomRoll'));
let raf = 0; function track(h, fn) { cancelAnimationFrame(raf); const f = () => { if (h.dead) return; fn(h.tick()); raf = requestAnimationFrame(f); }; f(); }
let loads = 0, tT = 0;
function toast(t) { const l = $('toast'); l.textContent = t; l.hidden = false; l.dataset.hold = 1; clearTimeout(tT); tT = setTimeout(() => { l.hidden = true; delete l.dataset.hold; }, 4600); }
async function sound(sets, n) {
  const late = setTimeout(() => { if (!$('toast').dataset.hold) { $('toast').textContent = 'Loading instruments …'; $('toast').hidden = false; } }, 350); loads++;
  try { await Sound.load(sets, n); } catch (e) { toast('The instruments did not load. You will hear a simple tone for now.'); }
  clearTimeout(late); if (--loads === 0 && !$('toast').dataset.hold) $('toast').hidden = true;
}
const line = (notes, set, k, n, width, gain) => ({ notes, inst: Sound.insts(set, n)[k], pan: n > 1 ? -width + 2 * width * k / (n - 1) : 0, gain });

let view = 'practice', session = null;
const VIEWS = ['practice', 'task', 'done', 'listening-room', 'progress'];
function show(v) {
  if (v !== view || v === 'task') Sound.stop();
  view = v; VIEWS.forEach(x => { $(x).hidden = x !== v; });
  document.querySelectorAll('header nav a').forEach(a => { a.hash === '#' + v || (a.hash === '#practice' && (v === 'task' || v === 'done')) ? a.setAttribute('aria-current', 'page') : a.removeAttribute('aria-current'); });
  if (v === 'practice') home(); if (v === 'listening-room') room(); if (v === 'progress') progress();
}
function route() { const h = location.hash.slice(1), v = ['practice', 'listening-room', 'progress'].includes(h) ? h : 'practice'; micOff(); session = null; show(v); scrollTo(0, 0); }
addEventListener('hashchange', route);
document.querySelectorAll('header nav a').forEach(a => a.addEventListener('click', () => { if (location.hash === a.hash) route(); }));

/* ---------- Home ---------- */
let heroH = null; const HERO = 17 * 192;
function home() {
  const n = total(), t = S.days[today()] || 0, s = streak();
  $('heroText').textContent = !n ? 'Train the ear that follows four lines at once. A session takes about eight minutes. The first tasks find your level, then the difficulty grows with you.'
    : (t ? `You have solved ${many(t, 'task')} today. ` : 'Today’s session is waiting. ') + (s > 1 ? `You have practised ${s} days in a row.` : 'Short and often works better than long and rarely.');
  $('go').innerHTML = PLAY + (n ? 'Start session' : 'Start first session');
  $('exList').innerHTML = SKILLS.map(u => { const e = S.ex[u.k], r = e && e.n ? e.r : 0; return `<button class="ex" data-k="${u.k}"><span><b>${u.name}</b>${u.text}</span><span class="lv">${r ? 'Level ' + one(r) : 'New'}<span class="steps" aria-hidden="true">${[...Array(10)].map((_, i) => `<i style="--p:${Math.round(Math.max(0, Math.min(1, r - i)) * 100)}%"></i>`).join('')}</span></span>${MORE}</button>`; }).join('');
  if (!heroH || heroH.dead) {
    $('heroPlay').innerHTML = PLAY + 'Listen'; const p = Music.byId.kdf1;
    heroRoll.set({ voices: p.voices.map((v, i) => ({ notes: v.filter(x => x.s < HERO), name: Music.NAMES[4][i] })), from: 0, to: (innerWidth < 640 ? 7 : 17) * 192, bar: p.bar, up: 0, fifths: p.fifths, lo: -9, hi: 13, meanLabels: true });
  }
}
async function heroSpin() {
  if (heroH && !heroH.dead) { heroH.stop(); return; }
  Sound.unlock(); await sound('strings', 4); if (view !== 'practice') return;
  const p = Music.byId.kdf1, o = heroRoll.o; $('heroPlay').innerHTML = STOP + 'Stop'; const to = o.to; if (to < HERO) { o.span = to; o.to = HERO; }
  heroH = Sound.play({ voices: p.voices.map((v, i) => line(v, 'strings', i, 4, .6, 1)), bpm: p.bpm, end: HERO, accent: p, onEnd: () => { heroRoll.t = -1; o.span = 0; o.to = to; heroRoll.draw(); $('heroPlay').innerHTML = PLAY + 'Listen'; } });
  track(heroH, t => { heroRoll.t = t; heroRoll.draw(); });
}
$('heroPlay').onclick = heroSpin; $('heroRoll').onclick = heroSpin;
$('go').onclick = () => S.set.who === null ? welcome(() => begin(plan())) : begin(plan());
$('exList').onclick = e => { const b = e.target.closest('.ex'); if (b) begin(Array(b.dataset.k === 'part' ? 5 : 8).fill(b.dataset.k)); };

/* ---------- Welcome ---------- */
function choose(who) { Object.assign(S.set, { who }, { choir: { answer: 'mic', part: true }, organ: { answer: 'keys', part: false }, student: { terms: true }, listener: {} }[who]); if (who !== 'choir' && who !== 'student') S.set.voice = null; }
function welcome(then) {
  const d = $('welcome'); $('wT').textContent = 'What brings you here?'; $('wP').textContent = 'Hear Every Voice adjusts the exercises to you. You can change this at any time.'; $('who').hidden = false; $('part4').hidden = true;
  $('who').innerHTML = Object.keys(WHO).map(k => `<button class="o" data-w="${k}"><span>${WHO[k][0]}<em>${WHO[k][1]}</em></span></button>`).join('');
  $('part4').innerHTML = Music.NAMES[4].map((n, i) => `<button class="o" data-p="${i}"><i class="dot" style="background:${COLOURS[i]}"></i>${n}</button>`).join('');
  const end = () => { save(); apply(); d.close(); then(); };
  $('who').onclick = e => { const b = e.target.closest('[data-w]'); if (!b) return; Sound.unlock(); choose(b.dataset.w); if (b.dataset.w !== 'choir') return end(); $('wT').textContent = 'Which part do you sing?'; $('wP').textContent = 'Exercises will favour your voice.'; $('who').hidden = true; $('part4').hidden = false; $('part4').firstChild.focus(); };
  $('part4').onclick = e => { const b = e.target.closest('[data-p]'); if (b) { Sound.unlock(); S.set.voice = +b.dataset.p; end(); } };
  $('skip').onclick = () => { Sound.unlock(); if (S.set.who === null) S.set.who = 'listener'; end(); };
  d.showModal();
}

/* ================= Session ================= */
function plan() {
  const L = S.set.len, keys = SKILLS.map(u => u.k).filter(k => k !== 'part' || S.set.part);
  if (keys.every(k => !(S.ex[k] && S.ex[k].n))) { const out = []; for (let i = 0; i < L; i++) out.push(keys[Math.floor(i * keys.length / L)]); return out; }
  /* weaker skills and those not practised for a while come first */
  const best = keys.map(k => { const e = E(k), t = e.last ? Math.min(7, (Date.now() - e.last) / 864e5) : 7; return [k, 11 - e.r + t * 1.4 + Math.random() * 3 + (k === 'part' && S.set.who === 'choir' ? 3 : 0)]; }).sort((a, b) => b[1] - a[1]).slice(0, 4).map(x => x[0]);
  return keys.filter(k => best.includes(k)).flatMap(k => Array(Math.round(L / best.length)).fill(k)).slice(0, L);
}
function begin(list) {
  Sound.unlock(); apply();
  session = { list, i: -1, res: [], was: Object.fromEntries([...new Set(list)].map(k => [k, E(k).r])), zones: { upper: [0, 0], inner: [0, 0], lower: [0, 0] } };
  show('task'); next();
}
let q = null, solved = false, plays = 0, run = 0, solo = -1;
const setOf = x => S.set.sound !== 'level' ? S.set.sound : S.set.who === 'organ' && x.L >= 6 ? 'organ' : x.sound;
function next() {
  micOff(); session.i++; if (session.i >= session.list.length) return finish();
  q = Music.make(session.list[session.i], E(session.list[session.i]).r); solved = false; plays = 0; solo = -1;
  $('exName').textContent = NAME[q.ex]; dots();
  $('prompt').textContent = q.prompt; $('verdict').hidden = true; $('mix').hidden = true; $('aid').hidden = false; $('times').textContent = '';
  const h = [], n = q.voices.length;
  if (q.boost > 0 && n > 1) h.push(q.pair ? 'outer voices louder' : 'target voice louder'); if (q.boost > 0 && q.pair && n === 2) h.pop(); if (q.guide) h.push('your line softly underneath'); if (q.width > 0 && n > 1) h.push(q.width > .4 ? 'voices spread wide' : 'voices slightly spread'); if (S.set.sound === 'level' && q.sound === 'mixed' && n > 1) h.push('different instruments');
  $('aids').textContent = `Level ${q.L}. ` + (h.length ? 'Help: ' + h.join(', ') : n > 1 ? 'No help' : '');
  roll.o = null; options(); scrollTo(0, 0);
  if (q.part) partIntro(); else play(true);
}
function dots() { $('dots').innerHTML = session.list.map((_, i) => `<i class="${i < session.res.length ? (session.res[i] ? 'y' : 'n') : i === session.i ? 'c' : ''}"></i>`).join(''); }
function curve(v) {
  const len = Music.lengthOf([v]), hi = Math.max(...v.map(n => n.m)), lo = Math.min(...v.map(n => n.m)), y = m => (58 - (m - lo) / Math.max(1, hi - lo) * 52).toFixed(1);
  return `<svg class="k" viewBox="0 0 300 64" preserveAspectRatio="none" aria-hidden="true"><path vector-effect="non-scaling-stroke" d="${v.map((n, i) => `${i ? 'L' : 'M'}${(n.s / len * 296 + 2).toFixed(1)} ${y(n.m)}L${((n.s + n.d) / len * 296 + 2).toFixed(1)} ${y(n.m)}`).join('')}"/></svg>`;
}
const ico = d => `<svg class="i" viewBox="0 0 20 20"><path d="${d}"/></svg>`;
const ICON = { contrary: ico('M3 8l13-5M12 2.5l4.5.5-2 4M3 12l13 5M14.5 13l2 4-4.5.5'), same: ico('M3 9l13-5M12 3.5l4.5.5-2 4M3 17l13-5M12 11.5l4.5.5-2 4'), parallel: ico('M3 9l13-5M12 3.5l4.5.5-2 4M3 17l13-5M12 11.5l4.5.5-2 4'), similar: ico('M3 9l13-7M11.6 2.3L16 2l-1.6 4.2M3 17l13-3M12.4 11.8L16 14l-3 2.8'), oblique: ico('M3 9l13-5M12 3.5l4.5.5-2 4M3 16h14') };
function options() {
  const o = $('opt'), own = !q.options.length; o.hidden = own; $('own').hidden = !own;
  if (q.ex === 'note') return noteBox(); if (q.part) return partBox();
  o.className = q.options[0].melody ? 'rows' : '';
  o.innerHTML = q.options.map((x, i) => x.melody
    ? `<div class="o tune"><button class="hear" data-h="${i}">${PLAY}Melody ${i + 1}</button><button class="take" data-a="${i}">This one</button></div>`
    : `<button class="o${x.contour ? ' curve' : ''}" data-a="${i}"${x.contour ? ` aria-label="Shape ${i + 1}"` : ''}><small>${i + 1}</small>${x.icon ? ICON[x.icon] : ''}${x.contour ? curve(x.contour) : `<span>${esc(x.label)}${x.hint ? `<em>${esc(x.hint)}</em>` : ''}</span>`}</button>`).join('');
}
$('opt').onclick = e => { const h = e.target.closest('[data-h]'), a = e.target.closest('[data-a]'); if (h) tune(+h.dataset.h); else if (a && !solved) answer(+a.dataset.a); };
async function tune(i) {
  Sound.unlock(); const id = ++run; Sound.stop(); await sound('piano', 1); if (view !== 'task' || id !== run) return;
  const h = Sound.play({ voices: [{ notes: q.options[i].melody, inst: 'piano', gain: 1 }], bpm: q.bpm, onEnd: () => { if (id === run && !solved) { roll.wave(null); big(true); } } });
  if (!solved) { big(false); track(h, t => { if (id === run && !solved) roll.wave(t / h.end); }); }
}
function big(on) { $('big').hidden = !on; if (on) $('status').textContent = ''; }

/* Before the answer: starting note or subject first, then the music, with only a sound wave to see.
   After the answer: the score, with any voice brought out. */
async function play(auto) {
  const id = ++run, set = setOf(q), n = q.voices.length, mineQ = q; Sound.stop(); micOff(); big(false); if (!solved) roll.wave(null);
  await sound([set, 'piano'], n); if (id !== run || q !== mineQ || view !== 'task') return;
  if (auto) await wait(380); if (id !== run || q !== mineQ) return;
  if (Sound.context().state !== 'running') { await wait(250); if (Sound.context().state !== 'running') { big(true); return; } }
  const beats = b => Math.round(b * q.bpm / 60 * Music.Q); let pre = 0, extra = [];
  if (!solved) {
    plays++; $('times').textContent = plays > 1 ? `Played ${plays} times` : '';
    if (q.pre === 'note') { const d = beats(.95), f = q.voices[q.target].notes[0]; extra = [{ ...f, s: 0, d }]; pre = d + beats(.55); }
    if (q.pre === 'theme') { extra = q.theme; pre = Music.lengthOf([q.theme]) + beats(.9); }
  }
  const low = Math.pow(10, -q.boost / 20), aim = k => q.pair ? q.pair.includes(k) : q.target === null || q.target === k;
  const vs = q.voices.map((v, k) => line(pre ? v.notes.map(x => ({ ...x, s: x.s + pre })) : v.notes, set, k, n, solved ? Math.max(q.width, .4) : q.width, solved ? (solo < 0 || solo === k ? 1 : .1) : aim(k) ? 1 : low));
  if (extra.length) vs.push({ notes: extra, inst: q.pre === 'theme' ? 'piano' : Sound.insts(set, n)[q.target], gain: .9, pan: 0 });
  const h = Sound.play({ voices: vs, bpm: q.bpm, accent: q.bar && { bar: q.bar, up: q.up + pre }, onEnd: () => { if (id !== run) return; roll.t = -1; if (solved) roll.draw(); else { roll.wave(null); big(true); } } });
  track(h, t => { if (id !== run) return; if (solved) { roll.t = t; roll.draw(); } else { roll.wave(t / h.end); $('status').textContent = t < pre ? (q.pre === 'note' ? `First note of ${Music.the(q.voices[q.target].name)}` : `The ${q.word} alone`) : q.pre ? 'Now the whole texture' : ''; } });
}
$('big').onclick = () => { Sound.unlock(); if (q.part && !solved) hearAll(); else play(); };

function answer(i) {
  const ok = i === q.answer, o = $('opt').children, mel = !!q.options[0].melody;
  [...o].forEach((x, k) => {
    if (k === q.answer) x.classList.add('r'); else x.classList.add(k === i ? 'f' : 'w');
    if (mel) { const b = x.querySelector('.take'); b.disabled = true; b.textContent = k === q.answer ? 'Correct' : k === i ? 'Your choice' : ''; b.hidden = !b.textContent; }
    else { x.disabled = true; if (k === q.answer) x.insertAdjacentHTML('beforeend', YES); else if (k === i) x.insertAdjacentHTML('beforeend', NO); }
  });
  reveal(ok, q.explain);
}
function reveal(ok, text, marks) {
  solved = true; micOff(); session.res.push(ok ? 1 : 0); dots(); if (zoned(q)) { const z = session.zones[zoneOf(q)]; z[1]++; if (ok) z[0]++; }
  record(q, ok, plays);
  $('vT').textContent = ok ? 'Correct' : 'Not quite'; $('vT').className = ok ? 'yes' : ''; $('vE').textContent = text; $('vS').textContent = q.source || `${q.title}, ${q.comp}. ${Music.cap(q.where)}`;
  $('verdict').hidden = false; $('next').textContent = session.i + 1 >= session.list.length ? 'See results' : 'Next'; $('status').textContent = ''; big(false); $('aid').hidden = true;
  const n = q.voices.length, C = colours(n); $('mix').hidden = false;
  $('mix').innerHTML = (n > 1 ? `<button data-m="-1">${PLAY}All</button>` : '') + q.voices.map((v, k) => `<button data-m="${n > 1 ? k : -1}"><i style="background:${C[k]}"></i>${n > 1 ? v.name : 'Play'}</button>`).join('');
  roll.set({ voices: q.voices, from: 0, to: Music.lengthOf(q.voices.map(v => v.notes)), focus: q.pair ? null : q.target, off: q.pair ? new Set(q.voices.map((_, k) => k).filter(k => !q.pair.includes(k))) : null, fifths: q.fifths, bar: q.bar, up: q.up, marks });
  solo = ok || q.target === null || q.pair ? -1 : q.target; press();
  if (!ok) play(true); else { run++; Sound.stop(); }        // after a mistake you hear the answer at once
  $('next').focus({ preventScroll: true });
  const r = $('verdict').getBoundingClientRect(); if (r.bottom > innerHeight) scrollBy({ top: r.bottom - innerHeight + 20, behavior: matchMedia('(prefers-reduced-motion:reduce)').matches ? 'auto' : 'smooth' });
}
const press = () => [...$('mix').children].forEach(b => b.setAttribute('aria-pressed', +b.dataset.m === solo));
$('mix').onclick = e => { const b = e.target.closest('[data-m]'); if (b) { Sound.unlock(); solo = +b.dataset.m; press(); roll.o.focus = solo >= 0 ? solo : null; play(); } };
$('roll').onclick = () => { if (solved) { Sound.unlock(); play(); } };
$('next').onclick = () => { Sound.unlock(); next(); };
$('quit').onclick = () => { micOff(); run++; if (session.res.length) finish(); else { session = null; show('practice'); } };

/* ---------- Microphone ---------- */
let mic = null, micGone = false;
const audioMode = t => { try { if (navigator.audioSession) navigator.audioSession.type = t; } catch (e) { /* iOS only */ } };
function micOff() { if (!mic) return; clearInterval(mic.t); mic.s.getTracks().forEach(t => t.stop()); try { mic.src.disconnect(); } catch (e) { /* already gone */ } mic = null; audioMode('playback'); }
async function micOn(read) {
  const mineQ = q; let s; audioMode('play-and-record');
  try { s = await navigator.mediaDevices.getUserMedia({ audio: { echoCancellation: false, noiseSuppression: false, autoGainControl: true } }); }
  catch (e) { audioMode('playback'); micGone = true; toast(e && e.name === 'NotFoundError' ? 'No microphone found. You can go on without one.' : 'The microphone is not available here. You can go on without one.'); return false; }
  if (q !== mineQ || solved || view !== 'task') { s.getTracks().forEach(t => t.stop()); audioMode('playback'); return false; }
  const c = Sound.context(), src = c.createMediaStreamSource(s), an = c.createAnalyser(), x = new Float32Array(4096); an.fftSize = 4096; src.connect(an);
  mic = { s, src, t: setInterval(() => { an.getFloatTimeDomainData(x); read(Pitch.detect(x, c.sampleRate).midi); }, 50) }; return true;
}

/* ---------- One note out of a chord: keyboard or voice ---------- */
let picked = null;
function noteBox() { S.set.answer === 'mic' && !micGone ? noteMic() : noteKeys(); }
function noteKeys() {
  /* eleven white keys around the goal, shifted at random so the position gives nothing away */
  const white = m => [0, 2, 4, 5, 7, 9, 11].includes(((m % 12) + 12) % 12), W = 11; let lo = q.goal.m; for (let left = 1 + Math.floor(Math.random() * (W - 2)); left > 0;) { lo--; if (white(lo)) left--; } while (!white(lo)) lo--;
  const ws = [], bs = []; for (let m = lo; ws.length < W; m++) white(m) ? ws.push(m) : bs.push([m, ws.length]);
  picked = null; const NM = ['C', 'C sharp', 'D', 'E flat', 'E', 'F', 'F sharp', 'G', 'A flat', 'A', 'B flat', 'B'];
  $('own').innerHTML = `<p>Tap keys until you hear the note you are looking for.</p><div id="keys" role="group" aria-label="Piano keyboard">${ws.map((m, i) => `<button class="wk" data-n="${m}" aria-label="${NM[m % 12]}" style="left:${i * 100 / W}%;width:${100 / W}%">${m % 12 === 0 ? 'C' : ''}</button>`).join('')}${bs.filter(b => b[1] > 0).map(([m, i]) => `<button class="bk" data-n="${m}" aria-label="${NM[m % 12]}" style="left:${i * 100 / W - 3}%;width:6%"></button>`).join('')}</div><div class="row"><button class="btn" id="check" disabled>Check</button>${micGone ? '' : `<button class="link" id="toMic">Sing it instead</button>`}</div>`;
  const tap = async b => { Sound.unlock(); picked = +b.dataset.n; $('keys').querySelectorAll('button').forEach(x => x.setAttribute('aria-pressed', x === b)); $('check').disabled = false; const id = ++run; Sound.stop(); roll.wave(null); big(true); await sound('piano', 1); if (id === run && !solved) Sound.play({ voices: [{ notes: [{ s: 0, d: 76, m: picked }], inst: 'piano', gain: 1 }], bpm: 60 }); };
  $('keys').onclick = e => { const b = e.target.closest('[data-n]'); if (b) tap(b); };
  $('check').onclick = () => { const ok = picked % 12 === q.goal.m % 12; $('own').hidden = true; reveal(ok, ok ? q.explain : `You chose ${keyName(picked)}. ${q.explain}`); };
  if ($('toMic')) $('toMic').onclick = () => { S.set.answer = 'mic'; save(); run++; Sound.stop(); big(true); noteMic(); };
}
/* names a played or sung key the way the passage would write it */
function keyName(m) { m = Math.round(m); const near = q.piece.voices.flat().find(n => (n.m - m) % 12 === 0); if (near) return Music.noteName(near); const flat = q.fifths < 0; return ['C', flat ? 'D♭' : 'C♯', 'D', flat ? 'E♭' : 'D♯', 'E', 'F', flat ? 'G♭' : 'F♯', 'G', flat ? 'A♭' : 'G♯', 'A', flat ? 'B♭' : 'A♯', 'B'][((m % 12) + 12) % 12]; }
function noteMic(msg) {
  $('own').innerHTML = `<p>Listen first, then sing. Any octave is fine. Hold the note steadily for about a second.</p><div class="row"><button class="btn" id="sing">${MIC}Sing</button><button class="link" id="toKeys">Use the keyboard instead</button></div><div id="hold" hidden><i></i></div><p id="singT" role="status" style="color:var(--soft)">${msg || ''}</p>`;
  $('toKeys').onclick = () => { micOff(); S.set.answer = 'keys'; save(); noteKeys(); };
  $('sing').onclick = async () => {
    Sound.unlock(); run++; Sound.stop(); roll.wave(null); big(true); $('sing').disabled = true;
    const goal = q.goal.m + Sound.offset(q.goal.m), judge = Pitch.judge(goal), t0 = Date.now();
    const on = await micOn(m => {
      const z = judge(m), b = $('hold'); if (b) b.firstChild.style.width = Math.round(z.steady * 100) + '%';
      if (z.done) { micOff(); $('own').hidden = true; const c = Math.round(Math.abs(z.off) * 100); reveal(z.ok, z.ok ? `You sang ${Music.noteName(q.goal)}${c > 12 ? `, ${c} cents ${z.off > 0 ? 'sharp' : 'flat'}` : ', right on pitch'}.` : `You sang ${keyName(z.midi - Sound.offset(((Math.round(z.midi) % 12) + 12) % 12))}. ${q.explain}`); }
      else if (Date.now() - t0 > 14000) { micOff(); noteMic('No steady note came through. Listen once more and try again.'); }
    });
    if (on) { $('hold').hidden = false; $('sing').innerHTML = MIC + 'Listening …'; $('singT').textContent = 'The microphone is on.'; } else if (micGone && !solved && q.ex === 'note') noteKeys();
  };
}

/* ---------- Hold your part ---------- */
const PRE = 192;                              // two beats starting note, two beats count-in
const ready = () => big(!(q.part && q.show && !solved));          // the play button must not cover the line to be sung
function partIntro() { if (q.show) scorePart(); else roll.wave(null); ready(); }
function scorePart() { roll.set({ voices: q.voices, from: 0, to: Music.lengthOf(q.voices.map(v => v.notes)), focus: q.target, fifths: q.fifths, bar: q.bar, up: q.up }); }
function partBox() {
  const me = Music.the(q.voices[q.target].name);
  $('own').innerHTML = `<p>Learn ${me} first, then sing it against the others. You hear your first note and two beats of count-in. ${micGone ? 'Afterwards you judge yourself.' : 'Wear headphones, so the microphone hears only you.'}</p><div class="row"><button class="btn quiet" id="mineB">${PLAY}My line</button><button class="btn quiet" id="allB">${PLAY}Everyone</button><button class="btn" id="singP">${MIC}Sing</button></div>${micGone ? '' : '<button class="link" id="noMic">Practise without microphone</button>'}<p id="singT" role="status" style="color:var(--soft)"></p>`;
  $('mineB').onclick = () => hearAll(true); $('allB').onclick = () => hearAll(); $('singP').onclick = () => singPart(!micGone); if ($('noMic')) $('noMic').onclick = () => singPart(false);
}
async function hearAll(only) {
  Sound.unlock(); const id = ++run, set = setOf(q), n = q.voices.length; Sound.stop(); micOff(); $('status').textContent = ''; if ($('singP')) $('singP').disabled = false; big(false); await sound(set, n); if (id !== run || view !== 'task' || solved) return;
  plays++; const h = Sound.play({ voices: q.voices.map((v, k) => line(v.notes, set, k, n, .4, only ? (k === q.target ? 1 : 0) : k === q.target ? 1 : .6)), bpm: q.bpm, accent: { bar: q.bar, up: q.up }, onEnd: () => { if (id !== run) return; roll.t = -1; if (q.show) roll.draw(); else roll.wave(null); ready(); } });
  track(h, t => { if (id !== run) return; if (q.show) { roll.t = t; roll.draw(); } else roll.wave(t / h.end); });
}
async function singPart(useMic) {
  Sound.unlock(); const id = ++run, set = setOf(q), n = q.voices.length, me = q.target, V = q.voices.map(v => v.notes), frames = []; Sound.stop(); big(false); $('singP').disabled = true;
  let h = null, lag = 0;
  if (useMic) { const on = await micOn(m => { if (h && !h.dead) frames.push({ t: h.tick() - PRE - lag, midi: m }); }); if (!on) { if (!solved && q.part && id === run) { partBox(); ready(); } return; } }
  await sound(set, n); if (id !== run || view !== 'task') return micOff();
  const c = Sound.context(); lag = ((c.outputLatency || .02) + (c.baseLatency || .01) + 4096 / 2 / c.sampleRate + .02) * q.bpm / 60 * Music.Q;
  const first = V[me][0], vs = V.map((v, k) => line(v.map(x => ({ ...x, s: x.s + PRE })), set, k, n, .5, k === me ? q.guide : 1));
  vs.push({ notes: [{ s: 0, d: 88, m: first.m }], inst: Sound.insts(set, n)[me], gain: 1, pan: 0 }, { notes: [{ s: 96, d: 6, m: 96 }, { s: 144, d: 6, m: 91 }], inst: 'click', gain: 1, pan: 0 });
  h = Sound.play({ voices: vs, bpm: q.bpm, accent: { bar: q.bar, up: q.up + PRE }, onEnd: async nat => {
    if (id !== run) return micOff(); roll.t = -1; if (!nat) return; await wait(useMic ? 120 : 0); if (id !== run) return; micOff(); $('status').textContent = '';
    if (!useMic) { $('own').innerHTML = '<p>Did you hold your line to the end?</p><div class="row"><button class="btn" id="yes">Yes, I held it</button><button class="btn quiet" id="no">Not yet</button></div>'; ready(); const f = ok => { $('own').hidden = true; reveal(ok, ok ? 'Now listen how your line fits in.' : 'Listen to your line in the texture, then try the next one.'); }; $('yes').onclick = () => f(true); $('no').onclick = () => f(false); return; }
    const r = Pitch.score(frames, V, me, Sound.offset);
    if (r.silent > r.total * .6) { partBox(); ready(); $('singT').textContent = 'The microphone heard too little. Move closer and try again.'; return; }
    const ok = r.hits / r.total >= .7, c2 = Math.round(Math.abs(r.bias) * 100); $('own').hidden = true;
    reveal(ok, `You held ${r.hits} of ${many(r.total, 'note')}.` + (r.drift !== null ? ` In places you slipped onto ${Music.the(q.voices[r.drift].name)}.` : '') + (r.hits && c2 >= 15 ? ` You sang about ${c2} cents ${r.bias > 0 ? 'sharp' : 'flat'} overall.` : ''), new Map(r.res.map(x => [x.n, x.state === 'hit' ? 'hit' : 'miss'])));
  } });
  track(h, t => { if (id !== run) return; const s = t - PRE; $('status').textContent = t < 96 ? 'Your first note' : t < 144 ? '2' : t < PRE ? '1' : s < 60 ? 'Sing' : ''; if (q.show) { roll.t = s < 0 ? -1 : s; roll.draw(); } else roll.wave(Math.max(0, s) / (h.end - PRE)); });
}

/* ---------- Results ---------- */
function finish() {
  Sound.stop(); run++; micOff(); const r = session.res, ok = r.reduce((a, b) => a + b, 0), keys = [...new Set(session.list.slice(0, r.length))], W = { upper: 'the upper voices', inner: 'the inner voices', lower: 'the lower voices' };
  const weak = Object.entries(session.zones).filter(([, x]) => x[1] >= 2).map(([k, x]) => [k, x[0] / x[1], x]).sort((a, b) => a[1] - b[1])[0];
  $('dT').textContent = `${ok} of ${r.length} correct`;
  $('dP').textContent = weak && weak[1] < .7 ? `Hardest today: ${W[weak[0]]}, ${weak[2][0]} of ${weak[2][1]}. Bring them out in the Listening Room.` : ok / r.length > .85 ? 'That was secure. Expect it to get harder.' : ok / r.length < .6 ? 'That was tough. The next session starts a little easier.' : 'About three in four is the right mix of success and challenge.';
  $('sum').innerHTML = keys.map(k => { const x = r.filter((_, j) => session.list[j] === k), a = session.was[k], b = E(k).r; return `<div><b>${NAME[k]}</b><span>${x.reduce((s, y) => s + y, 0)} of ${x.length}</span><strong>Level ${one(a)}${Math.abs(b - a) < .05 ? '' : ' → ' + one(b)}</strong></div>`; }).join('');
  session = null; show('done'); scrollTo(0, 0);
}
$('again').onclick = () => begin(plan()); $('home').onclick = () => { if (location.hash === '#practice' || !location.hash) route(); else location.hash = '#practice'; };

/* ================= Listening Room ================= */
const R = { p: null, h: null, pos: 0, on: [], focus: -1, gaps: false };
const PIECE = { choir: 'c269', organ: 'avemaris', student: 'wtk1', listener: 'inv8' };
function room() {
  const sel = $('piece');
  if (!sel.options.length) { const g = {}; Music.pieces.forEach(p => (g[p.group] = g[p.group] || []).push(p)); sel.innerHTML = Object.keys(g).map(k => `<optgroup label="${esc(k)}">${g[k].map(p => `<option value="${p.id}">${esc(p.title)}</option>`).join('')}</optgroup>`).join(''); }
  $('roomPlay').innerHTML = PLAY + 'Play';
  if (!R.p) { $('roomSound').value = S.set.who === 'organ' ? 'organ' : S.set.who === 'choir' ? 'strings' : 'piano'; piece(Music.byId[S.set.room] ? S.set.room : PIECE[S.set.who] || 'inv8'); } else drawRoom();
}
function piece(id) {
  if (R.h) R.h.stop(); R.p = Music.byId[id]; R.pos = 0; R.on = R.p.voices.map(() => true); R.gaps = false; const n = R.p.voices.length, my = Music.myPart(n); R.focus = S.set.who === 'choir' && my !== null ? my : -1;
  $('piece').value = id; $('rT').textContent = R.p.title; $('rS').textContent = `${R.p.comp}, ${R.p.sub}. ${n} voices, ${many(Music.bars(R.p), 'bar')}`; drawRoom();
}
$('piece').onchange = e => { S.set.room = e.target.value; save(); piece(e.target.value); };
const roomBpm = () => R.p.bpm * $('tempo').value / 100;
const levels = () => R.on.map((a, k) => !a ? 0 : R.focus < 0 || R.focus === k ? 1 : R.on.length === 2 ? .3 : .22);
function drawRoom() {
  const p = R.p, n = p.voices.length, C = colours(n), NM = Music.NAMES[n], all = p.voices.flat();
  roomRoll.set({ voices: p.voices.map((v, i) => ({ notes: v, name: NM[i] })), from: 0, to: p.end, span: Math.min(p.end, Math.round((innerWidth < 640 ? 5 : 9) * p.bpm / 60 * 48)), bar: p.bar, up: p.up, fifths: p.fifths, focus: R.focus < 0 ? null : R.focus, off: new Set(R.on.map((a, i) => a ? -1 : i)), pos: R.pos, lo: Math.min(...all.map(x => x.p)), hi: Math.max(...all.map(x => x.p)) });
  if (R.h && !R.h.dead) { roomRoll.t = R.h.tick(); roomRoll.draw(); }
  $('voices').innerHTML = NM.map((x, i) => `<div class="st"><b><i class="dot" style="background:${C[i]}"></i>${x}</b><button class="tg" data-f="${i}" aria-pressed="${R.focus === i}" aria-label="Bring out ${Music.the(x)}">Bring out</button><button class="tg" data-s="${i}" aria-pressed="${!R.on[i]}" aria-label="Mute ${Music.the(x)}">Mute</button></div>`).join('');
  $('gaps').setAttribute('aria-pressed', R.gaps); $('gaps').disabled = R.focus < 0;
  $('gapsT').textContent = R.focus < 0 ? 'Bring out a voice first. It will then fall silent every other two bars while you keep hearing it in your mind.' : R.gaps ? `${Music.cap(Music.the(NM[R.focus]))} falls silent every other two bars. Keep it going in your mind until it returns.` : `Turn this on and ${Music.the(NM[R.focus])} falls silent every other two bars while you keep hearing it in your mind.`;
  $('tempoT').textContent = $('tempo').value + '%'; posText();
}
const barText = t => `Bar ${Math.max(1, Math.min(Music.bars(R.p), Music.barNo(R.p, t)))} of ${Music.bars(R.p)}`;
function posText() { $('pos').value = Math.round(R.pos / R.p.end * 1000); $('pos').setAttribute('aria-valuetext', barText(R.pos)); $('barT').textContent = barText(R.pos); }
async function roomSpin() {
  if (R.h && !R.h.dead) { R.h.stop(); return; }
  Sound.unlock(); apply(); const p = R.p, n = p.voices.length, set = $('roomSound').value; await sound(set, n); if (view !== 'listening-room' || R.p !== p || (R.h && !R.h.dead)) return;
  if (R.pos >= p.end - 24) R.pos = 0; const g = levels(); $('roomPlay').innerHTML = STOP + 'Stop';
  R.h = Sound.play({ voices: p.voices.map((v, k) => line(v, set, k, n, .5, g[k])), bpm: roomBpm(), from: R.pos, end: p.end, accent: p, gate: (k, x) => !(R.gaps && k === R.focus && Math.floor((x.s - p.up) / p.bar / 2) % 2 === 1),
    onEnd: nat => { if (R.p !== p) return; if (nat) R.pos = 0; roomRoll.t = -1; roomRoll.o.pos = R.pos; roomRoll.draw(); $('roomPlay').innerHTML = PLAY + 'Play'; posText(); } });
  track(R.h, t => { R.pos = t; roomRoll.t = t; roomRoll.draw(); if (!drag) posText(); });
}
$('roomPlay').onclick = roomSpin; let drag = false;
const jump = t => { const p = R.p, on = R.h && !R.h.dead; if (on) R.h.stop(); R.pos = Math.max(0, Math.min(p.end - 24, p.up + Math.round((t - p.up) / (p.bar / 2)) * p.bar / 2)); roomRoll.o.pos = R.pos; roomRoll.t = -1; roomRoll.draw(); posText(); if (on) roomSpin(); };
$('pos').oninput = e => { drag = true; $('barT').textContent = barText(e.target.value / 1000 * R.p.end); }; $('pos').onchange = e => { drag = false; jump(e.target.value / 1000 * R.p.end); };
$('roomRoll').onclick = e => jump(roomRoll.x2t(e.clientX - $('roomRoll').getBoundingClientRect().left));
$('voices').onclick = e => {
  const f = e.target.closest('[data-f]'), s = e.target.closest('[data-s]'); if (!f && !s) return;
  if (f) { const i = +f.dataset.f; R.focus = R.focus === i ? -1 : i; if (R.focus < 0) R.gaps = false; else R.on[i] = true; } else { const i = +s.dataset.s; R.on[i] = !R.on[i]; if (!R.on[i] && R.focus === i) { R.focus = -1; R.gaps = false; } }
  if (R.h && !R.h.dead) levels().forEach((v, k) => R.h.gain(k, v)); drawRoom(); $('voices').querySelector(f ? `[data-f="${f.dataset.f}"]` : `[data-s="${s.dataset.s}"]`).focus();
};
$('gaps').onclick = () => { R.gaps = !R.gaps; drawRoom(); };
$('tempo').oninput = () => { $('tempoT').textContent = $('tempo').value + '%'; if (R.h && !R.h.dead) R.h.tempo(roomBpm()); };
$('roomSound').onchange = () => { if (R.h && !R.h.dead) { R.h.stop(); roomSpin(); } };

/* ================= Progress ================= */
function progress() {
  const n = total(), Z = { upper: 'Upper voices', inner: 'Inner voices', lower: 'Lower voices' }, C = { upper: COLOURS[0], inner: COLOURS[1], lower: COLOURS[2] };
  const f = Object.entries(S.zones).filter(([, x]) => x[1] >= 5).map(([k, x]) => [k, x[0] / x[1]]).sort((a, b) => a[1] - b[1]), gap = f.length > 1 && f[f.length - 1][1] - f[0][1] > .08;
  $('pT').textContent = !n ? 'Your listening profile starts here' : gap ? `${Z[f[0][0]]} are hardest for you` : 'How well you hear each voice';
  $('pP').textContent = !n ? 'After your first session you will see which voices you hear securely and how your levels develop.' : 'Share of correct answers when you had to follow a particular voice.';
  $('ears').innerHTML = Object.keys(Z).map(k => { const [a, b] = S.zones[k], w = b ? Math.round(a / b * 100) : 0; return `<div>${Z[k]}<i style="--w:${w}%;--c:${C[k]}"></i><span>${b ? w + '%' : 'No data'}</span></div>`; }).join('');
  $('levels').innerHTML = SKILLS.map(u => { const e = S.ex[u.k], h = e && e.n ? [1, ...e.hist].slice(-60) : [], d = h.map((r, i) => `${i ? 'L' : 'M'}${(i / (h.length - 1) * 100).toFixed(1)} ${(38 - (r - 1) / 9 * 36).toFixed(1)}`).join(''); return `<div class="hi"><b>${u.name}<small>${e && e.n ? `${many(e.n, 'task')}, ${Math.round(e.ok / e.n * 100)}% correct` : 'Not practised yet'}</small></b><svg viewBox="0 0 100 40" preserveAspectRatio="none" aria-hidden="true"><path d="M0 38H100" style="stroke:var(--line);stroke-width:1"/><path d="${d}"/></svg><strong>${e && e.n ? one(e.r) : '–'}</strong></div>`; }).join('');
  const t = [...Array(28)].map((_, i) => { const d = new Date(); d.setDate(d.getDate() - 27 + i); return [d, S.days[today(d)] || 0]; }), m = Math.max(12, ...t.map(x => x[1])), fmt = d => d.toLocaleDateString('en-GB', { day: 'numeric', month: 'long' }), used = t.filter(x => x[1]).length;
  $('days').innerHTML = t.map(([d, x]) => `<i class="${x ? '' : 'z'}" style="height:${x ? Math.max(6, x / m * 100) : 2}%" title="${fmt(d)}: ${many(x, 'task')}"></i>`).join('');
  $('daysL').innerHTML = `<span>${fmt(t[0][0])}</span><span>${many(t.reduce((a, x) => a + x[1], 0), 'task')} on ${many(used, 'day')}</span><span>Today</span>`;
}

/* ================= Settings ================= */
const dlg = $('settings');
function pickOne(id, vals, key, after) { $(id).innerHTML = vals.map(([v, t]) => `<button class="tg" data-v='${JSON.stringify(v)}' aria-pressed="${S.set[key] === v}">${t}</button>`).join(''); $(id).onclick = e => { const b = e.target.closest('[data-v]'); if (!b) return; const v = JSON.parse(b.dataset.v); S.set[key] = v; if (after) after(v); save(); apply(); fill(); const p = $(id).querySelector('[aria-pressed=true]'); if (p) p.focus(); }; }
function fill() {
  $('vol').value = S.set.vol; $('temper').value = S.set.temper;
  pickOne('wWho', Object.keys(WHO).map(k => [k, WHO[k][0]]), 'who', v => { const keep = S.set.voice; choose(v); S.set.voice = keep; R.p = null; });
  pickOne('wVoice', [[null, 'Any'], [0, 'Soprano'], [1, 'Alto'], [2, 'Tenor'], [3, 'Bass']], 'voice');
  pickOne('wSound', [['level', 'By level'], ['piano', 'Piano'], ['organ', 'Organ'], ['strings', 'Strings'], ['winds', 'Winds']], 'sound');
  pickOne('wPitch', [[415, 'A = 415'], [440, 'A = 440'], [442, 'A = 442'], [466, 'A = 466']], 'a4');
  pickOne('wLen', [[8, '8'], [12, '12'], [20, '20']], 'len'); pickOne('wAnswer', [['keys', 'Playing'], ['mic', 'Singing']], 'answer', () => { micGone = false; });
  pickOne('wPart', [[true, 'Include'], [false, 'Leave out']], 'part'); pickOne('wTerms', [[false, 'Simple'], [true, 'Exam terms']], 'terms');
}
$('openSet').onclick = () => { fill(); $('reset').textContent = 'Reset progress'; delete $('reset').dataset.j; dlg.showModal(); };
$('closeSet').onclick = () => dlg.close(); dlg.onclick = e => { if (e.target === dlg) dlg.close(); }; dlg.onclose = () => { if (view === 'listening-room') room(); };
$('vol').oninput = e => { S.set.vol = +e.target.value; apply(); save(); }; $('temper').onchange = e => { S.set.temper = e.target.value; apply(); save(); };
$('reset').onclick = e => { const b = e.target; if (!b.dataset.j) { b.dataset.j = 1; b.textContent = 'Delete all levels and history?'; return; } S = { ...fresh(), set: S.set, epoch: Date.now() }; try { OLD.forEach(k => localStorage.removeItem(k)); } catch (x) { /* nothing to remove */ } save(); dlg.close(); if (!session) show(view); toast('Progress has been reset.'); };

/* ================= Keyboard ================= */
addEventListener('keydown', e => {
  if (document.querySelector('dialog[open]') || e.metaKey || e.ctrlKey || e.altKey || /SELECT|INPUT/.test(e.target.tagName)) return;
  if (e.code === 'Space' && view === 'listening-room' && e.target.tagName !== 'BUTTON') { e.preventDefault(); roomSpin(); }
  if (view !== 'task' || !session) return;
  if (e.code === 'Space') { if (!solved && e.target.closest && e.target.closest('#own')) return; e.preventDefault(); if (e.repeat) return; if (solved) $('next').click(); else if (!mic) $('big').onclick(); }
  else if (e.key === 'Escape') $('quit').click();
  else if (/^[1-4]$/.test(e.key) && !solved && q.options[+e.key - 1]) answer(+e.key - 1);
  else if (e.key.toLowerCase() === 's' && solved && q.target !== null) { const b = $('mix').querySelector(`[data-m="${q.target}"]`); if (b) b.click(); }
});

/* ================= App icon and installation ================= */
function icon() {
  const c = document.createElement('canvas'); c.width = c.height = 256; const g = c.getContext('2d'); g.fillStyle = '#6a1226'; g.beginPath(); g.roundRect(14, 14, 228, 228, 52); g.fill(); g.clip(); g.lineWidth = 19; g.lineCap = 'round'; g.lineJoin = 'round';
  [[[40, 74], [100, 74], [130, 56], [216, 56]], [[84, 112], [134, 112], [164, 94], [216, 94]], [[40, 142], [96, 142], [128, 164], [216, 164]], [[116, 200], [216, 200]]].forEach((l, i) => { g.strokeStyle = COLOURS[i]; g.beginPath(); l.forEach((p, k) => k ? g.lineTo(...p) : g.moveTo(...p)); g.stroke(); }); return c.toDataURL('image/png');
}
async function desktop() {
  if (!window.claude || !claude.use) return; const d = await claude.use('desktop'); if (!d) return;
  if (d.app && d.app.dock) d.app.dock.setIcon(icon()).catch(() => {});
  if (!d.install || d.fs) return; const b = $('inst');
  const upd = s => { if (s === 'opened' || s === 'cancelled') return; const has = s === 'installed'; $('instBox').hidden = !(s === 'available' || (has && d.install.open)); b.textContent = has ? 'Open the app' : 'Install as an app'; b.onclick = () => (has ? d.install.open() : d.install.request()).then(upd, () => toast('That did not work. Installing is only possible in the Claude desktop app.')); };
  upd(await d.install.state());
}

/* ================= Start ================= */
apply();
if (document.fonts) document.fonts.ready.then(() => [heroRoll, roll, roomRoll].forEach(r => r.o && r.draw()));
$('go').textContent = 'Loading scores …'; $('go').disabled = true;
fetch('data/scores.json').then(r => { if (!r.ok) throw new Error(r.status); return r.json(); }).then(d => {
  Music.init(d); $('go').disabled = false; route(); connect().catch(() => {}); desktop().catch(() => {});
}).catch(() => { $('heroText').textContent = 'The scores did not load. Please reload the page.'; $('go').textContent = 'Reload'; $('go').disabled = false; $('go').onclick = () => location.reload(); });
}
