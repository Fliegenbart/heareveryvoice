/* The score picture: every voice is a coloured ribbon on a real grand staff.
   Height is the written position (line or space), accidentals and key signature are exact, length is duration. */
const COLOURS = ['#ffd978', '#ff9a78', '#86d3d6', '#f7f1ec'];
const colours = n => n === 1 ? [COLOURS[0]] : n === 2 ? [COLOURS[0], COLOURS[2]] : COLOURS.slice(0, n);
const PATHS = Object.fromEntries(Object.entries(GLYPHS).map(([k, d]) => [k, new Path2D(d)]));

class Staff {
  constructor(cv) { this.cv = cv; this.g = cv.getContext('2d'); this.o = null; this.t = -1; this.ro = new ResizeObserver(() => this.draw()); this.ro.observe(cv); }

  /* o: {voices: [{notes, name}], from, to, fifths, bar, up, focus, off: Set, span, pos, lo, hi, marks: Map(note → 'hit' | 'miss')} */
  set(o) { this.o = o; this.t = -1; this.draw(); }
  view() { const o = this.o; if (!o.span) return [o.from, o.to]; const t = this.t < 0 ? o.pos || o.from : this.t, a = Math.max(o.from, Math.min(Math.max(o.from, o.to - o.span), t - o.span * .3)); return [a, a + o.span]; }
  size() {
    const r = this.cv.getBoundingClientRect(), d = Math.min(2.5, window.devicePixelRatio || 1), w = Math.round(r.width * d), h = Math.round(r.height * d);
    if (this.cv.width !== w || this.cv.height !== h) { this.cv.width = w; this.cv.height = h; }
    this.g.setTransform(d, 0, 0, d, 0, 0); this.g.clearRect(0, 0, r.width, r.height); return [r.width, r.height];
  }
  layout(W, H) {
    const o = this.o, all = o.voices.flatMap(v => v.notes), lo = Math.min(-12, (o.lo === undefined ? Math.min(...all.map(n => n.p)) : o.lo) - 1), hi = Math.max(13, (o.hi === undefined ? Math.max(...all.map(n => n.p)) : o.hi) + 1);
    const row = H / (hi - lo + 2), margin = Math.max(W < 560 ? 12 : 20, (W - 1000) / 2 + 40), names = W >= 640, label = names ? 104 : 0, key = Math.abs(o.fifths || 0) * row * 1.9;
    return { lo, hi, row, names, x0: margin, clef: margin + label, L: margin + label + row * 6.4 + key + 10, R: W - (o.span ? 0 : margin * .5) };
  }
  x2t(px) { const r = this.cv.getBoundingClientRect(), { L, R } = this.layout(r.width, r.height), [a, b] = this.view(); return a + (px - L) / (R - L) * (b - a); }
  glyph(k, x, y, row) { const g = this.g, s = row * 8 / 1000; g.save(); g.translate(x, y); g.scale(s, -s); g.fill(PATHS[k]); g.restore(); }

  draw() {
    const g = this.g, o = this.o; if (!o || !this.cv.offsetParent) return;
    const [W, H] = this.size(), { lo, hi, row, names, x0, clef, L, R } = this.layout(W, H), [a, b] = this.view();
    const X = t => L + (t - a) / (b - a) * (R - L), Y = p => (hi - p + 1) * row, th = Math.max(5, Math.min(17, row * 1.5)), C = colours(o.voices.length);
    /* staff lines, clefs, key signature */
    g.fillStyle = '#ffffff42'; for (const p of [-10, -8, -6, -4, -2, 2, 4, 6, 8, 10]) g.fillRect(clef - 4, Y(p) - .5, W - clef + 4, 1);
    g.fillStyle = '#ffffff22'; if (o.bar) for (let t = o.up + Math.ceil((a - o.up) / o.bar) * o.bar; t < b; t += o.bar) if (X(t) > L + 1) g.fillRect(X(t), Y(10), 1, Y(-10) - Y(10));
    g.fillStyle = '#ffffff42'; g.fillRect(clef - 4, Y(10), 1.5, Y(-10) - Y(10));
    g.fillStyle = '#ffe9e2'; this.glyph('g', clef + 2, Y(4), row); this.glyph('f', clef + 2, Y(-4), row);
    const f = o.fifths || 0; for (let i = 0; i < Math.abs(f); i++) { const p = f > 0 ? [10, 7, 11, 8, 5, 9, 6][i] : [6, 9, 5, 8, 4, 7, 3][i]; for (const s of [0, -14]) this.glyph(f > 0 ? 's' : 'b', clef + row * 6.2 + i * row * 1.9, Y(p + s), row); }
    /* voices */
    const labels = []; g.save(); g.beginPath(); g.rect(L - 6, 0, W, H); g.clip();
    const order = o.voices.map((_, k) => k).sort((x, y) => (x === o.focus) - (y === o.focus));      // the voice in focus is drawn on top
    for (const k of order) {
      const v = o.voices[k], dim = o.focus !== undefined && o.focus !== null ? o.focus !== k : !!(o.off && o.off.has(k)), col = C[k]; let first = null, prev = null;
      g.globalAlpha = dim ? .3 : 1; g.strokeStyle = col; g.fillStyle = col;
      for (const n of v.notes) {
        const e = n.s + n.d; if (e < a) { prev = n; continue; } if (n.s > b) break;
        const x = X(Math.max(n.s, a - (b - a) * .1)), w = Math.max(3, X(Math.min(e, b + (b - a) * .1)) - x - 1.5), y = Y(n.p); if (!first) first = n;
        if (prev && n.s - prev.s - prev.d < 14) { g.lineWidth = Math.max(1.5, th * .24); g.beginPath(); g.moveTo(X(prev.s + prev.d) - 3, Y(prev.p)); g.lineTo(x + 3, y); g.stroke(); }
        /* ledger lines */
        if (!dim) { g.fillStyle = '#ffffff42'; const lx = x - 4, lw = Math.min(w, 26) + 8; for (let q = 12; q <= n.p; q += 2) g.fillRect(lx, Y(q) - .5, lw, 1); for (let q = -12; q >= n.p; q -= 2) g.fillRect(lx, Y(q) - .5, lw, 1); if (n.p === 0) g.fillRect(lx, Y(0) - .5, lw, 1); g.fillStyle = col; }
        const on = this.t >= n.s && this.t < e && !dim, miss = o.marks && o.marks.get(n) === 'miss';
        if (on) { g.fillStyle = '#ffffff'; g.beginPath(); g.roundRect(x - 2.5, y - th / 2 - 2.5, w + 5, th + 5, th / 2 + 2.5); g.fill(); g.fillStyle = col; }
        g.beginPath(); g.roundRect(x, y - th / 2, w, th, th / 2);
        if (miss) { g.fillStyle = '#4d0a1a'; g.fill(); g.lineWidth = 2; g.beginPath(); g.roundRect(x + 1, y - th / 2 + 1, Math.max(2, w - 2), th - 2, th / 2); g.stroke(); g.fillStyle = col; } else g.fill();
        /* an accidental appears whenever the note departs from the key signature */
        const al = Music.alteration(n), key = Music.inKey(((n.p % 7) + 7) % 7, f);
        if (al !== key && !dim) { const G = { '-2': 'bb', '-1': 'b', 0: 'n', 1: 's', 2: 'x' }[al], r = Math.min(row, 7.5); if (G) { g.fillStyle = '#ffe9e2'; this.glyph(G, x + 1, y - th / 2 - r * 1.9, r * .8); g.fillStyle = col; } }
        prev = n;
      }
      const at = (first || v.notes[0] || { p: 0 }).p, avg = v.notes.length ? v.notes.reduce((s, n) => s + n.p, 0) / v.notes.length : 0;
      labels.push({ y: Y(o.span || o.meanLabels ? avg : at), t: v.name, c: col, d: dim, k });
    }
    g.restore(); g.globalAlpha = 1;
    if (names && o.voices.length > 1) {
      labels.sort((x, y) => x.k - y.k); const gap = 20;
      labels.forEach((l, i) => { l.y = Math.max(i ? labels[i - 1].y + gap : 12, Math.min(l.y, H - 12 - (labels.length - 1 - i) * gap)); });
      g.font = '700 15px "Schibsted Grotesk",sans-serif'; g.textAlign = 'left'; g.textBaseline = 'middle';
      for (const l of labels) { g.globalAlpha = l.d ? .55 : 1; g.fillStyle = l.c; g.fillText(l.t, x0, l.y); } g.globalAlpha = 1;
    }
    if (this.t >= a && this.t <= b) { g.fillStyle = '#ffffff'; g.fillRect(X(this.t) - 1, 4, 2, H - 8); }
  }

  /* While a task is open only the sound wave is shown. It gives nothing away about the voices. */
  wave(p) {
    if (!this.cv.offsetParent) return; const g = this.g, [W, H] = this.size(), d = this.buf || (this.buf = new Float32Array(2048));
    const x0 = Math.max(20, (W - 1000) / 2 + 40), w = W - 2 * x0; g.lineWidth = 3; g.lineJoin = 'round'; g.strokeStyle = '#fff6f1';
    g.beginPath();
    if (p !== null && Sound.wave(d)) for (let i = 0; i <= 160; i++) { const f = i / 160, y = H / 2 + Math.max(-.42, Math.min(.42, d[Math.floor(f * 1500)] * Math.sin(Math.PI * f) * .95)) * H; i ? g.lineTo(x0 + f * w, y) : g.moveTo(x0, y); }
    else { g.globalAlpha = .35; g.moveTo(x0, H / 2); g.lineTo(x0 + w, H / 2); }
    g.stroke(); g.globalAlpha = 1; g.fillStyle = '#ffffff30'; g.beginPath(); g.roundRect(x0, H - 14, w, 5, 3); g.fill();
    if (p) { g.fillStyle = '#fff6f1'; g.beginPath(); g.roundRect(x0, H - 14, Math.max(5, w * Math.min(1, p)), 5, 3); g.fill(); }
  }
}
