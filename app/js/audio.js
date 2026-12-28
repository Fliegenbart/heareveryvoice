/* Sound: recorded instruments, one channel per voice (level, stereo position), one shared room. */
const Sound = (() => {
  /* [recorded MIDI pitch, deviation in semitones] */
  const SAMPLES = {
    violin: [[55, .01], [57, .015], [59, -.021], [62, -.002], [66, .023], [69, .017], [72, .003], [76, .001], [79, -.01], [83, -.02], [86, .002]],
    viola: [[48, .006], [50, -.004], [52, .003], [55, -.001], [59, -.018], [62, .004], [65, .021], [69, .024], [72, -.002], [76, .031], [79, -.003], [83, -.01]],
    cello: [[36, -.003], [40, -.042], [43, -.012], [47, .001], [50, -.001], [53, .019], [57, -.001], [60, -.014], [64, -.019], [67, -.023], [71, -.009], [74, -.007]],
    flute: [[60, .019], [64, -.003], [69, -.005], [72, .01], [76, .006], [81, .022], [84, -.055], [88, -.004], [93, -.039]],
    oboe: [[58, .06], [62, .019], [65, -.003], [70, .007], [74, .021], [82, .01], [86, -.121], [89, .02]],
    clarinet: [[50, .039], [53, .016], [58, .008], [62, .023], [65, .056], [70, .027], [74, .029], [77, .05], [82, .04], [86, .065]],
    bassoon: [[43, .001], [45, -.004], [48, -.009], [55, -.004], [57, .004], [60, .004], [64, .001], [67, -.002], [69, -.011], [72, -.001]],
    organ: [[36, -.054], [39, .083], [42, .066], [45, .015], [48, -.004], [51, .028], [54, .039], [57, .035], [60, .019], [63, .001], [66, .002], [69, -.024], [72, -.035], [75, -.029], [78, -.006], [81, -.003], [84, -.034], [87, -.079], [90, -.039], [93, -.016]],
    piano: [30, 33, 36, 39, 42, 45, 48, 51, 54, 57, 60, 63, 66, 69, 72, 75, 78, 81, 84, 87, 90, 93].map(m => [m, 0])
  };
  /* Which instrument plays which voice, from top to bottom */
  const SETS = {
    mixed: { 1: ['oboe'], 2: ['oboe', 'cello'], 3: ['oboe', 'clarinet', 'cello'], 4: ['oboe', 'clarinet', 'viola', 'cello'] },
    strings: { 1: ['violin'], 2: ['violin', 'cello'], 3: ['violin', 'viola', 'cello'], 4: ['violin', 'violin', 'viola', 'cello'] },
    winds: { 1: ['flute'], 2: ['flute', 'bassoon'], 3: ['flute', 'clarinet', 'bassoon'], 4: ['flute', 'oboe', 'clarinet', 'bassoon'] },
    piano: {}, organ: {}
  };
  const REL = { piano: .16, organ: .09, violin: .14, viola: .14, cello: .16, flute: .1, oboe: .08, clarinet: .09, bassoon: .1 };
  const TRIM = { piano: 1.2, organ: 1.3, oboe: .95, flute: 1.35, clarinet: 1.3, bassoon: 1.3, violin: 1.2, viola: 1.25, cello: 1.35 };
  const OFFSET = { violin: .05, viola: .05, cello: .05 };     // skips the slow start of the bow

  let ctx = null, master, wet, ana, volume = .8;
  const buf = {}, loading = {};
  const insts = (set, n) => SETS[set] && SETS[set][n] ? SETS[set][n] : Array(n).fill(set);

  function context() {
    if (!ctx) {
      ctx = new (window.AudioContext || window.webkitAudioContext)({ latencyHint: 'interactive' });
      try { if (navigator.audioSession) navigator.audioSession.type = 'playback'; } catch (e) { /* iOS only */ }
      const comp = ctx.createDynamicsCompressor();
      comp.threshold.value = -8; comp.ratio.value = 6; comp.attack.value = .004; comp.release.value = .2;
      master = ctx.createGain(); master.gain.value = volume;
      ana = ctx.createAnalyser(); ana.fftSize = 2048;
      master.connect(comp); comp.connect(ctx.destination); comp.connect(ana);
      const conv = ctx.createConvolver(), n = Math.floor(ctx.sampleRate * 1.7), ir = ctx.createBuffer(2, n, ctx.sampleRate);
      for (let c = 0; c < 2; c++) {
        const d = ir.getChannelData(c); let lp = 0;
        for (let i = 0; i < n; i++) { const t = i / n, k = .55 - .45 * t; lp += k * ((Math.random() * 2 - 1) - lp); d[i] = i < 400 ? 0 : lp * Math.pow(1 - t, 3.2); }
      }
      conv.buffer = ir; wet = ctx.createGain(); wet.gain.value = .3; wet.connect(conv).connect(master);
    }
    return ctx;
  }
  /* must be called from a click */
  function unlock() { const c = context(); if (c.state !== 'running') c.resume().catch(() => {}); }
  function setVolume(v) { volume = v; if (master) master.gain.setTargetAtTime(v, ctx.currentTime, .02); }

  /* One file per instrument. Notes sit in slots of equal length, the exact onset is found inside the slot. */
  const SLOT = name => name === 'piano' ? 7.4 : 5.4;
  function loadInst(name) {
    if (!loading[name]) {
      loading[name] = (async () => {
        const r = await fetch(`sound/${name}.mp3`); if (!r.ok) throw new Error(name + ' ' + r.status);
        const b = await context().decodeAudioData(await r.arrayBuffer()), d = b.getChannelData(0), bank = {};
        SAMPLES[name].forEach(([m], i) => {
          let on = Math.floor((i * SLOT(name) + .06) * b.sampleRate); const max = on + .25 * b.sampleRate;
          while (on < max && Math.abs(d[on]) < .004) on++;
          bank[m] = { b, on: Math.max(0, on / b.sampleRate - .003), len: SLOT(name) - .4 };
        });
        buf[name] = bank;
      })().catch(e => { delete loading[name]; throw e; });
    }
    return loading[name];
  }
  async function load(sets, n) {
    const need = new Set(); for (const s of [].concat(sets)) for (const i of insts(s, n || 4)) need.add(i);
    await Promise.all([...need].map(loadInst));
  }

  function click(m, t, gain, dest) {
    const o = ctx.createOscillator(), g = ctx.createGain(); o.frequency.value = 440 * Math.pow(2, (m - 69) / 12);
    g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(gain * .5, t + .002); g.gain.exponentialRampToValueAtTime(.0005, t + .06);
    o.connect(g).connect(dest); o.start(t); o.stop(t + .08); return o;
  }

  function strike(inst, m, t, dur, gain, dest) {
    if (inst === 'click') return click(m, t, gain, dest);
    const bank = buf[inst], g = ctx.createGain(), rel = REL[inst] || .1; let src;
    const x = m + offset(m);
    let best = null; if (bank) for (const [k, tune] of SAMPLES[inst]) if (bank[k] && (!best || Math.abs(k - m) < Math.abs(best[0] - m))) best = [k, tune];
    if (best) {
      src = ctx.createBufferSource(); src.buffer = bank[best[0]].b;
      src.playbackRate.value = Math.pow(2, (x - best[0] - best[1]) / 12);
      src.start(t, bank[best[0]].on + (OFFSET[inst] || 0), bank[best[0]].len);
      gain *= TRIM[inst] || 1;
    } else {                                                      // fallback if the recordings do not load
      src = ctx.createOscillator(); src.type = 'triangle'; src.frequency.value = 440 * Math.pow(2, (x - 69) / 12); src.start(t); gain *= .3;
    }
    const a = OFFSET[inst] ? .03 : .004, hold = Math.max(t + a, t + dur);
    g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(gain, t + a);
    g.gain.setValueAtTime(gain, hold); g.gain.setTargetAtTime(0, hold, rel / 2.5);
    src.connect(g).connect(dest); src.stop(hold + rel * 2.5);
    return src;
  }

  /* Tuning: reference pitch and temperament, as offsets in semitones from equal temperament at A = 440 */
  const TEMPERAMENTS = {
    equal: null,
    vallotti: [0, 94.135, 196.09, 298.045, 392.18, 501.955, 592.18, 698.045, 796.09, 894.135, 1000, 1090.225],
    werckmeister: [0, 90.225, 192.18, 294.135, 390.225, 498.045, 588.27, 696.09, 792.18, 888.27, 996.09, 1092.18],
    meantone: [0, 76.049, 193.157, 310.265, 386.314, 503.422, 579.471, 696.578, 772.627, 889.735, 1006.843, 1082.892]
  };
  let ref = 0, temper = null;
  function setTuning(a4, name) { ref = 12 * Math.log2(a4 / 440); temper = TEMPERAMENTS[name] || null; }
  const offset = m => ref + (temper ? (temper[m % 12] - 100 * (m % 12) - (temper[9] - 900)) / 100 : 0);

  let current = null;
  const stop = () => { if (current) current.stop(); };

  /* voices: [{notes, inst, gain, pan}], times in ticks. accent: {bar, up} adds a gentle metrical emphasis. Returns a handle. */
  function play({ voices, bpm, from = 0, end, gate, accent, onEnd }) {
    stop(); unlock();
    const live = new Set(), ch = voices.map(v => {
      const g = ctx.createGain(); g.gain.value = v.gain === undefined ? 1 : v.gain; let out = g;
      if (ctx.createStereoPanner) { const p = ctx.createStereoPanner(); p.pan.value = v.pan || 0; g.connect(p); out = p; }
      out.connect(master); out.connect(wet); return { g, out, i: v.notes.findIndex(n => n.s + n.d > from + 1) };
    });
    ch.forEach(c => { if (c.i < 0) c.i = Infinity; });
    let spt = 60 / bpm / 48, t0 = ctx.currentTime + .09, base = from, timer = 0, dead = false;
    const last = end || Math.max(...voices.flatMap(v => v.notes.map(n => n.s + n.d)));
    const tick = () => dead ? last : Math.max(from, base + (ctx.currentTime - t0) / spt);
    const level = .62 / Math.pow(voices.length, .35);
    /* bar line a touch stronger, off-beats a touch lighter: the same for every voice, so it gives nothing away */
    const weight = s => { if (!accent || !accent.bar) return 1; const r = (((s - accent.up) % accent.bar) + accent.bar) % accent.bar; return r === 0 ? 1.08 : r % 48 === 0 ? 1 : .92; };
    function pump() {
      if (dead) return;
      const horizon = ctx.currentTime + (document.hidden ? 1.6 : .4);
      voices.forEach((v, k) => {
        const c = ch[k];
        while (c.i < v.notes.length) {
          const n = v.notes[c.i], s = Math.max(n.s, from), t = t0 + (s - base) * spt; if (t > horizon || s >= last) break;
          c.i++;
          if (gate && !gate(k, n)) continue;
          const src = strike(v.inst, n.m, Math.max(t, ctx.currentTime), (Math.min(n.s + n.d, last) - s) * spt * .985, level * weight(n.s), c.g);
          live.add(src); src.onended = () => live.delete(src);
        }
      });
      if (tick() >= last) finish(true);
    }
    function finish(natural) {
      if (dead) return; dead = true; clearInterval(timer);
      if (!natural) { ch.forEach(c => c.g.gain.setTargetAtTime(0, ctx.currentTime, .02)); setTimeout(() => live.forEach(s => { try { s.stop(); } catch (e) { /* already over */ } }), 120); }
      setTimeout(() => ch.forEach(c => c.out.disconnect()), 2500);
      if (current === h) current = null;
      if (onEnd) onEnd(!!natural);
    }
    const h = {
      tick, end: last, stop: () => finish(false), get dead() { return dead; },
      gain(k, v) { ch[k].g.gain.setTargetAtTime(v, ctx.currentTime, .04); },
      tempo(b) { const now = tick(); base = now; t0 = ctx.currentTime; spt = 60 / b / 48; }
    };
    current = h; timer = setInterval(pump, 50); pump();
    return h;
  }

  const wave = a => { if (ana) ana.getFloatTimeDomainData(a); return !!ana; };
  return { wave, insts, setTuning, offset, load, play, stop, unlock, setVolume, context, get playing() { return current; } };
})();
